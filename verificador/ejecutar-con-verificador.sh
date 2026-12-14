#!/bin/bash
# Envoltorio que FALLA CERRADO. El verificador es SIEMPRE el de esta carpeta (no se pasa por parametro). Uso: ejecutar-con-verificador.sh ORDEN SIG CARGA DEST
V="$(cd "$(dirname "$0")" && pwd)/verificar-orden.sh"
[ -x "$V" ] || { echo "DETENIDO: verificador no disponible (falla cerrada)"; exit 2; }
SAL=$("$V" "$@" 2>&1); RC=$?
[ $RC -eq 0 ] && echo "$SAL" | grep -q '^ACEPTADA' || { echo "DETENIDO: $SAL (rc=$RC)"; exit 2; }
echo "$SAL"; exit 0
