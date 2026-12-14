#!/bin/bash
# Registra la orden ANTES de trabajar; exclusivo (rechaza id/nonce ya registrados). Uso: registrar-orden.sh ORDEN.txt
set -u; RAIZ=$(git rev-parse --show-toplevel 2>/dev/null) || exit 1; REG="$RAIZ/estado/registro-ordenes.tsv"; [ -f "$REG" ] || exit 1
ID=$(grep -E '^id=' "$1"|head -1|cut -d= -f2-); N=$(grep -E '^nonce=' "$1"|head -1|cut -d= -f2-); [ -n "$ID" ] && [ -n "$N" ] || exit 1
L="$REG.lock"; i=0; until mkdir "$L" 2>/dev/null; do i=$((i+1)); [ $i -gt 50 ] && exit 1; sleep 0.1; done; trap 'rmdir "$L"' EXIT
grep -qE "^$ID	|	$N(	|$)" "$REG" && { echo "DUPLICADA"; exit 1; }
printf '%s\t%s\t%s\t%s\n' "$ID" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "iniciada" "$N" >> "$REG"
