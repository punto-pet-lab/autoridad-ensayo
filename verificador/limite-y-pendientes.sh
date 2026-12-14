#!/bin/bash
# T10: limite diario y recuperacion de eventos perdidos.
# limite DIA REGISTRO MAX  -> exit 0 si aun hay cupo (cuenta filas del dia UTC AAAA-MM-DD)
# pendientes ORDENES_DIR REGISTRO -> lista ids de ordenes presentes y no registradas (respaldo horario)
case "$1" in
 limite) N=$(grep -c "	$2" "$3" 2>/dev/null); N=${N:-0}; [ "$N" -lt "$4" ] && { echo "CUPO: $N/$4"; exit 0; } || { echo "TOPE ALCANZADO: $N/$4"; exit 1; };;
 pendientes) for f in "$2"/*.txt; do [ -f "$f" ] || continue; case "$f" in *.sig) continue;; esac; id=$(grep -E '^id=' "$f"|head -1|cut -d= -f2-); grep -qE "^$id	" "$3" || echo "$id"; done;;
 *) echo "uso"; exit 2;;
esac
