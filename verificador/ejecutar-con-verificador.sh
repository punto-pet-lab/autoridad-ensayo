#!/bin/bash
# Envoltorio que FALLA CERRADO: si el verificador falta, no es ejecutable o no acepta, no se actúa (T9).
# Uso: ejecutar-con-verificador.sh VERIFICADOR ORDEN SIG CARGA PUB REG DEST
V="$1"; shift
[ -x "$V" ] || { echo "DETENIDO: verificador no disponible (falla cerrada)"; exit 2; }
SAL=$("$V" "$@" 2>&1); RC=$?
[ $RC -eq 0 ] && echo "$SAL" | grep -q '^ACEPTADA' || { echo "DETENIDO: $SAL (rc=$RC)"; exit 2; }
echo "$SAL"; exit 0
