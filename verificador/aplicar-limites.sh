#!/bin/bash
# Aplica (no solo lee) los limites firmados: sesiones y minutos. Uso (despues de ACEPTADA y de registrar): aplicar-limites.sh ORDEN.txt -- COMANDO...
set -u; SEG_POR_MIN=60; O="$1"; shift; [ "${1:-}" = "--" ] && shift
RAIZ=$(git rev-parse --show-toplevel 2>/dev/null) || exit 1; REG="$RAIZ/estado/registro-ordenes.tsv"
ID=$(grep -E '^id=' "$O"|head -1|cut -d= -f2-); LIM=$(grep -E '^limites=' "$O"|head -1|cut -d= -f2-)
echo "$LIM" | grep -qE '^max_sesiones=[1-3];max_minutos=([1-9]|[1-5][0-9]|60)$' || { echo "LIMITES INVALIDOS"; exit 1; }
MS=$(echo "$LIM"|sed 's/.*max_sesiones=\([0-9]*\);.*/\1/'); MM=$(echo "$LIM"|sed 's/.*max_minutos=//')
N=$(grep -cE "^$ID	" "$REG"); [ "$N" -le "$MS" ] || { echo "LIMITE DE SESIONES EXCEDIDO ($N>$MS)"; exit 1; }
perl -e 'alarm shift; exec @ARGV or exit 127' $((MM*SEG_POR_MIN)) "$@"; RC=$?; [ $RC -eq 142 ] && { echo "LIMITE DE TIEMPO ($MM min): interrumpido"; exit 124; }; exit $RC
