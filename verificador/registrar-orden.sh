#!/bin/bash
# Registra la orden ANTES de trabajar (anti-recursion/duplicado). Uso: registrar-orden.sh ORDEN.txt REGISTRO.tsv ESTADO
set -eu
ID=$(grep -E '^id=' "$1"|head -1|cut -d= -f2-); N=$(grep -E '^nonce=' "$1"|head -1|cut -d= -f2-)
printf '%s\t%s\t%s\t%s\n' "$ID" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "${3:-iniciada}" "$N" >> "$2"
