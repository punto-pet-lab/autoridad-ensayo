#!/bin/bash
# Parada de emergencia: la referencia refs/locks/PARADA en el remoto significa PARAR. FALLA CERRADO: no poder consultar = parar.
#   parar REMOTO | reanudar REMOTO | estado REMOTO (0 libre; 1 PARADA; 3 NO CONSULTABLE=parar)
#   vigilar REMOTO MAX_S | ejecutar REMOTO INTERVALO_S -- COMANDO...  (interrumpe de verdad el comando y su grupo de procesos al detectar parada o fallo de consulta; salida 5 parada, 3 no consultable)
AQUI="$(cd "$(dirname "$0")" && pwd)"; . "$AQUI/../verificador/comun.sh"; PLAZO=10
W=$(mktemp -d) || exit 3; trap 'rm -rf "$W"' EXIT; git init -q "$W"; G="git -C $W -c user.name=lab -c user.email=lab@lab.invalid"
consulta(){ o=$(conplazo $PLAZO git ls-remote "$1" refs/locks/PARADA 2>/dev/null) || return 3; [ -n "$o" ] && return 1; return 0; }
case "$1" in
 parar) T=$($G mktree </dev/null); C=$($G commit-tree "$T" -m "PARADA $(date -u +%FT%TZ)"); conplazo 30 $G push -q "$2" "+$C:refs/locks/PARADA";;
 reanudar) conplazo 30 $G push -q "$2" ":refs/locks/PARADA";;
 estado) consulta "$2"; rc=$?; case $rc in 0) echo "SIN PARADA";; 1) echo "PARADA";; *) echo "NO CONSULTABLE: PARAR";; esac; exit $rc;;
 vigilar) E=0; while [ $E -lt "$3" ]; do consulta "$2"; rc=$?; [ $rc -ne 0 ] && { echo "detenido a los ${E}s (rc=$rc)"; exit $rc; }; sleep 5; E=$((E+5)); done; echo "sin parada"; exit 0;;
 ejecutar) R="$2"; INT="$3"; shift 4
   perl -e 'setpgrp(0,0); exec @ARGV or exit 127' "$@" & PID=$!
   while kill -0 $PID 2>/dev/null; do consulta "$R"; rc=$?
     if [ $rc -ne 0 ]; then kill -TERM -$PID 2>/dev/null; sleep 1; kill -KILL -$PID 2>/dev/null; wait $PID 2>/dev/null; echo "INTERRUMPIDO (consulta rc=$rc)"; [ $rc -eq 1 ] && exit 5 || exit 3; fi
     sleep "$INT"; done; wait $PID; exit $?;;
 *) exit 2;;
esac
