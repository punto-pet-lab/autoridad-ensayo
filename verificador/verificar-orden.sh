#!/bin/bash
# Verificador de ordenes firmadas — MODO EFECTIVO. Falla cerrado. Sin variables de entorno ni parametros para huella, reloj, registro o clave:
# la clave publica es la de ../AUTORIDAD.pub (este mismo repo, SHA fijado por Direccion), la huella esperada esta escrita aqui, el reloj es el del sistema, el registro es estado/registro-ordenes.tsv de la raiz del repo de trabajo.
# Uso: verificar-orden.sh ORDEN.txt ORDEN.txt.sig CARGA RUTA_DESTINO
set -u
AQUI="$(cd "$(dirname "$0")" && pwd)"; . "$AQUI/comun.sh"
FP="SHA256:5DA7m8fvNf3/Oq+LZjYKVDrUr+922GSbrZNGTPMOOWM"; PRINC="direccion-ensayo@punto-pet"; NS="hp-ensayo"; MIN_EPOCH=1797206400   # 2026-12-14: reloj anterior = reloj sospechoso
rech(){ echo "RECHAZADA: $1"; exit 1; }
[ $# -eq 4 ] || rech "uso incorrecto"
ORD="$1"; SIG="$2"; CARGA="$3"; DEST="$4"; PUB="$AQUI/../AUTORIDAD.pub"
RAIZ=$(git rev-parse --show-toplevel 2>/dev/null) || rech "sin repositorio de trabajo"; REG="$RAIZ/estado/registro-ordenes.tsv"
for f in "$ORD" "$SIG" "$CARGA" "$PUB" "$REG"; do [ -f "$f" ] || rech "falta archivo: $(basename "$f")"; done
command -v ssh-keygen >/dev/null 2>&1 || rech "sin ssh-keygen"
NOW=$(date +%s); [ "$NOW" -ge "$MIN_EPOCH" ] || rech "reloj del sistema sospechoso"; AHORA=$(date -u +%Y-%m-%dT%H:%M:%SZ)
OBS=$(ssh-keygen -l -f "$PUB" 2>/dev/null | awk '{print $2}'); [ "$OBS" = "$FP" ] || rech "huella de AUTORIDAD.pub distinta de la fijada"
TMP=$(mktemp -d) || rech "sin temporal"; trap 'rm -rf "$TMP"' EXIT
printf '%s namespaces="%s" %s\n' "$PRINC" "$NS" "$(awk '{print $1" "$2}' "$PUB")" > "$TMP/as"
ssh-keygen -Y verify -f "$TMP/as" -I "$PRINC" -n "$NS" -s "$SIG" < "$ORD" >/dev/null 2>&1 || rech "firma invalida, de otra clave o orden modificada"
g(){ grep -E "^$1=" "$ORD" | head -1 | cut -d= -f2-; }
ID=$(g id); ALC=$(g alcance); SHA=$(g sha256_carga); CAD=$(g caduca_utc); NONCE=$(g nonce); LIM=$(g limites)
for v in "$ID" "$ALC" "$SHA" "$CAD" "$NONCE" "$LIM"; do [ -n "$v" ] || rech "campo obligatorio vacio"; done
echo "$ID" | grep -qE '^[A-Z0-9-]{3,40}$' || rech "id con formato invalido"
echo "$CAD" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$' || rech "caducidad con formato invalido"
echo "$LIM" | grep -qE '^max_sesiones=[1-3];max_minutos=([1-9]|[1-5][0-9]|60)$' || rech "limites ausentes, invalidos o por encima del tope duro"
[ "$AHORA" \< "$CAD" ] || rech "orden caducada"
[ "$(sha "$CARGA")" = "$SHA" ] || rech "SHA de la carga distinto del firmado"
case "$DEST" in *..*|/*) rech "ruta de destino sospechosa";; esac
case "$DEST" in "$ALC"*) :;; *) rech "ruta fuera del alcance firmado";; esac
if grep -qE "^$ID	|	$NONCE(	|$)" "$REG"; then rech "orden duplicada o nonce reutilizado"; fi
echo "ACEPTADA: id=$ID alcance=$ALC caduca=$CAD limites=$LIM"; exit 0
