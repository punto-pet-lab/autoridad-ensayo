#!/bin/bash
# limite (tope diario DURO = 3, dia UTC actual, registro fijo) | pendientes (ordenes/ vs registro, respaldo horario)
set -u; MAX=3; RAIZ=$(git rev-parse --show-toplevel 2>/dev/null) || exit 1; REG="$RAIZ/estado/registro-ordenes.tsv"; [ -f "$REG" ] || exit 1
case "$1" in
 limite) HOY=$(date -u +%F); N=$(grep -c "	$HOY" "$REG"); N=${N:-0}; [ "$N" -lt "$MAX" ] && { echo "CUPO: $N/$MAX"; exit 0; } || { echo "TOPE ALCANZADO: $N/$MAX"; exit 1; };;
 pendientes) for f in "$RAIZ"/ordenes/*.txt; do [ -f "$f" ] || continue; id=$(grep -E '^id=' "$f"|head -1|cut -d= -f2-); [ -n "$id" ] && ! grep -qE "^$id	" "$REG" && echo "$id"; done; exit 0;;
 *) exit 2;;
esac
