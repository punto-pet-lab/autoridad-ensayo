#!/bin/bash
# Candado con CAS y fencing MONOTONICO sobre referencias Git. La referencia refs/locks/NOMBRE NUNCA se borra: liberar la deja libre (owner vacio) CONSERVANDO el token,
# asi readquirir siempre sube el token (1,2,3...). Cada commit lleva owner, token, exp (epoch).
#   adquirir REMOTO NOMBRE DUENO TTL_S | renovar REMOTO NOMBRE DUENO TOKEN TTL_S | liberar REMOTO NOMBRE DUENO TOKEN
#   publicar REMOTO NOMBRE DUENO TOKEN RAMA SHA TTL_S  (HP_REPO = repo que contiene SHA): verifica dueno, token, CADUCIDAD y PARADA, y publica rama + renueva candado en UN push atomico con lease
#   leer REMOTO NOMBRE
# Salidas: 0 ok; 1 rechazado/ocupado; 3 NO SE PUDO CONSULTAR el remoto o respuesta inesperada (fallar cerrado, escalar); 4 PARADA activa.
set -u; AQUI="$(cd "$(dirname "$0")" && pwd)"; . "$AQUI/../verificador/comun.sh"
PLAZO=15; cmd="$1"; R="$2"; N="$3"; REF="refs/locks/$N"; W=$(mktemp -d) || exit 3; trap 'rm -rf "$W"' EXIT
git init -q "$W" || exit 3; G="git -C $W -c user.name=lab -c user.email=lab@lab.invalid"
now(){ date +%s; }
cur(){ o=$(conplazo $PLAZO git ls-remote "$R" "$REF" 2>/dev/null) || return 3; printf '%s' "$o" | awk '{print $1}'; }
par(){ o=$(conplazo $PLAZO git ls-remote "$R" "refs/locks/PARADA" 2>/dev/null) || return 3; [ -n "$o" ] && return 4; return 0; }
fetchlock(){ conplazo $PLAZO $G fetch -q "$R" "+$REF:refs/l" 2>/dev/null; }
field(){ $G log -1 --format=%B refs/l 2>/dev/null | grep -E "^$1=" | cut -d= -f2-; }
mk(){ T=$($G mktree </dev/null); P=""; [ -n "${4:-}" ] && P="-p $4"; $G commit-tree "$T" $P -m "owner=$1
token=$2
exp=$3"; }
push(){ conplazo 30 $G push -q "$@" 2>/dev/null; }
case "$cmd" in
 adquirir)
   O="$4"; TTL="$5"; S=$(cur) || exit 3
   if [ -z "$S" ]; then C=$(mk "$O" 1 $(( $(now)+TTL )) ""); push "$R" "$C:$REF" && { echo 1; exit 0; } || exit 1; fi
   fetchlock || exit 3; EXP=$(field exp); TK=$(field token); OW=$(field owner); [ -n "$EXP" ] && [ -n "$TK" ] || exit 3
   case "$TK" in ''|*[!0-9]*) exit 3;; esac
   [ -z "$OW" ] || [ "$(now)" -gt "$EXP" ] || exit 1
   NT=$((TK+1)); C=$(mk "$O" "$NT" $(( $(now)+TTL )) "$S")
   push --force-with-lease="$REF:$S" "$R" "$C:$REF" && { echo "$NT"; exit 0; } || exit 1;;
 renovar)
   O="$4"; TK="$5"; TTL="$6"; S=$(cur) || exit 3; [ -n "$S" ] || exit 1; fetchlock || exit 3
   [ "$(field owner)" = "$O" ] && [ "$(field token)" = "$TK" ] || exit 1; [ "$(now)" -le "$(field exp)" ] || exit 1
   C=$(mk "$O" "$TK" $(( $(now)+TTL )) "$S"); push --force-with-lease="$REF:$S" "$R" "$C:$REF" && exit 0 || exit 1;;
 liberar)
   O="$4"; TK="$5"; S=$(cur) || exit 3; [ -n "$S" ] || exit 1; fetchlock || exit 3
   [ "$(field owner)" = "$O" ] && [ "$(field token)" = "$TK" ] || exit 1
   C=$(mk "" "$TK" 0 "$S"); push --force-with-lease="$REF:$S" "$R" "$C:$REF" && exit 0 || exit 1;;
 publicar)
   G="git -C ${HP_REPO:?definir HP_REPO} -c user.name=lab -c user.email=lab@lab.invalid"
   O="$4"; TK="$5"; RAMA="$6"; SHA="$7"; TTL="$8"; S=$(cur) || exit 3; [ -n "$S" ] || exit 1; fetchlock || exit 3
   [ "$(field owner)" = "$O" ] && [ "$(field token)" = "$TK" ] || exit 1
   [ "$(now)" -le "$(field exp)" ] || { echo "candado vencido: no se publica"; exit 1; }
   par; PR=$?; [ $PR -eq 4 ] && { echo "PARADA activa: no se publica"; exit 4; }; [ $PR -eq 0 ] || { echo "no se pudo consultar la parada: no se publica"; exit 3; }
   C=$(mk "$O" "$TK" $(( $(now)+TTL )) "$S")
   push --atomic --force-with-lease="$REF:$S" "$R" "$SHA:refs/heads/$RAMA" "$C:$REF" && exit 0 || exit 1;;
 leer) S=$(cur) || exit 3; [ -n "$S" ] || { echo "SIN CANDADO"; exit 0; }; fetchlock || exit 3; echo "owner=$(field owner) token=$(field token) exp=$(field exp)";;
 *) exit 2;;
esac
