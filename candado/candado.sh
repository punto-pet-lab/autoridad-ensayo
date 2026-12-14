#!/bin/bash
# Candado con CAS y fencing sobre referencias Git (ENSAYO). El servidor Git decide (force-with-lease = comparar-y-cambiar).
# El candado es la referencia refs/locks/NOMBRE; su commit lleva: owner, token (fencing, creciente), exp (epoch).
#   adquirir REMOTO NOMBRE DUENO TTL_S        -> imprime TOKEN o falla (1 = ocupado/vigente)
#   renovar  REMOTO NOMBRE DUENO TOKEN TTL_S  -> solo el dueno con ese token
#   liberar  REMOTO NOMBRE DUENO TOKEN        -> solo el dueno con ese token (borrado condicionado)
#   publicar REMOTO NOMBRE DUENO TOKEN RAMA SHA TTL_S -> (con HP_REPO=repo que contiene SHA) push ATOMICO: rama + renovacion del candado con lease; si se perdio, TODO falla
#   leer     REMOTO NOMBRE
# Sin resultado fiable del servidor: exit 3 (escalar; sin recuperacion automatica). PARADA activa: exit 4.
set -u
cmd="$1"; R="$2"; N="$3"; REF="refs/locks/$N"; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
git init -q "$W"; G="git -C $W -c user.name=lab -c user.email=lab@lab.invalid"
now(){ date +%s; }
cur(){ git ls-remote "$R" "$REF" 2>/dev/null | awk '{print $1}'; }
fetchlock(){ $G fetch -q "$R" "+$REF:refs/l" 2>/dev/null; }
field(){ $G log -1 --format=%B refs/l 2>/dev/null | grep -E "^$1=" | cut -d= -f2-; }
mk(){ T=$($G mktree </dev/null); P=""; [ -n "${4:-}" ] && P="-p $4"; $G commit-tree "$T" $P -m "owner=$1
token=$2
exp=$3"; }
case "$cmd" in
 adquirir)
   O="$4"; TTL="$5"; S=$(cur)
   if [ -z "$S" ]; then
     C=$(mk "$O" 1 $(( $(now)+TTL )) ""); $G push -q "$R" "$C:$REF" 2>/dev/null && { echo 1; exit 0; } || exit 1
   fi
   fetchlock || exit 3; EXP=$(field exp); TK=$(field token); [ -n "$EXP" ] && [ -n "$TK" ] || exit 3
   [ "$(now)" -gt "$EXP" ] || exit 1
   NT=$((TK+1)); C=$(mk "$O" "$NT" $(( $(now)+TTL )) "$S")
   $G push -q --force-with-lease="$REF:$S" "$R" "$C:$REF" 2>/dev/null && { echo "$NT"; exit 0; } || exit 1;;
 renovar)
   O="$4"; TK="$5"; TTL="$6"; S=$(cur); [ -n "$S" ] || exit 1; fetchlock || exit 3
   [ "$(field owner)" = "$O" ] && [ "$(field token)" = "$TK" ] || exit 1
   [ "$(now)" -le "$(field exp)" ] || exit 1
   C=$(mk "$O" "$TK" $(( $(now)+TTL )) "$S"); $G push -q --force-with-lease="$REF:$S" "$R" "$C:$REF" 2>/dev/null && exit 0 || exit 1;;
 liberar)
   O="$4"; TK="$5"; S=$(cur); [ -n "$S" ] || exit 1; fetchlock || exit 3
   [ "$(field owner)" = "$O" ] && [ "$(field token)" = "$TK" ] || exit 1
   $G push -q --force-with-lease="$REF:$S" "$R" ":$REF" 2>/dev/null && exit 0 || exit 1;;
 publicar)
   G="git -C ${HP_REPO:?definir HP_REPO (repositorio con el commit a publicar)} -c user.name=lab -c user.email=lab@lab.invalid"
   O="$4"; TK="$5"; RAMA="$6"; SHA="$7"; TTL="$8"; S=$(cur); [ -n "$S" ] || exit 1; fetchlock || exit 3
   [ "$(field owner)" = "$O" ] && [ "$(field token)" = "$TK" ] || exit 1
   git ls-remote "$R" "refs/locks/PARADA" 2>/dev/null | grep -q . && { echo "PARADA activa: no se publica"; exit 4; }
   C=$(mk "$O" "$TK" $(( $(now)+TTL )) "$S")
   $G push -q --atomic --force-with-lease="$REF:$S" "$R" "$SHA:refs/heads/$RAMA" "$C:$REF" 2>/dev/null && exit 0 || exit 1;;
 leer) S=$(cur); [ -n "$S" ] || { echo "LIBRE"; exit 0; }; fetchlock || exit 3; echo "owner=$(field owner) token=$(field token) exp=$(field exp)";;
 *) exit 2;;
esac
