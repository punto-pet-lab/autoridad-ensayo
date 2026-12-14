#!/bin/bash
# Para DIRECCION, en su Mac: crea y firma una orden de ENSAYO (ficticia). La frase de paso la teclea solo Direccion.
# Uso: firmar-orden.sh ID ALCANCE ARCHIVO_CARGA CADUCA_UTC   ej: firmar-orden.sh ORD-T01 resultados/ carga.txt 2026-12-20T00:00:00Z
set -eu; ID="$1"; ALC="$2"; CARGA="$3"; CAD="$4"; KEY="${HP_CLAVE_ENSAYO:-$HOME/HP-ENSAYO-AUTORIDAD}"
[ -f "$CARGA" ] || { echo "no existe $CARGA"; exit 1; }
SHA=$(shasum -a 256 "$CARGA" | awk '{print $1}'); NONCE=$(uuidgen | tr 'A-Z' 'a-z')
printf 'id=%s\nalcance=%s\nsha256_carga=%s\ncaduca_utc=%s\nnonce=%s\nlimites=max_sesiones=1;max_minutos=30\n' "$ID" "$ALC" "$SHA" "$CAD" "$NONCE" > "orden_$ID.txt"
ssh-keygen -Y sign -f "$KEY" -n hp-ensayo "orden_$ID.txt"; echo "Creados: orden_$ID.txt y orden_$ID.txt.sig"
