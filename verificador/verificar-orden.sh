#!/bin/bash
# Verificador de ordenes firmadas (ENSAYO, datos ficticios). Falla cerrado: cualquier duda = RECHAZADA (exit 1).
# Uso: verificar-orden.sh ORDEN.txt ORDEN.txt.sig CARGA AUTORIDAD.pub REGISTRO.tsv RUTA_DESTINO [AHORA_UTC]
# Variables: HP_FP_ESPERADA (huella fija de AUTORIDAD.pub; por defecto la de ensayo real)
set -u
FP_DEF="SHA256:5DA7m8fvNf3/Oq+LZjYKVDrUr+922GSbrZNGTPMOOWM"
FP="${HP_FP_ESPERADA:-$FP_DEF}"; PRINC="direccion-ensayo@punto-pet"; NS="hp-ensayo"
rech(){ echo "RECHAZADA: $1"; exit 1; }
[ $# -ge 6 ] || rech "uso incorrecto"
ORD="$1"; SIG="$2"; CARGA="$3"; PUB="$4"; REG="$5"; DEST="$6"; AHORA="${7:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}"
for f in "$ORD" "$SIG" "$CARGA" "$PUB" "$REG"; do [ -f "$f" ] || rech "falta archivo: $(basename "$f")"; done
command -v ssh-keygen >/dev/null || rech "sin ssh-keygen"
# 1. La clave publica debe ser exactamente la fijada
OBS=$(ssh-keygen -l -f "$PUB" 2>/dev/null | awk '{print $2}'); [ "$OBS" = "$FP" ] || rech "huella de AUTORIDAD.pub distinta de la fijada"
# 2. Firma valida (namespace y principal fijos); cubre TODO el contenido de la orden
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
KEYLINE=$(awk '{print $1" "$2}' "$PUB"); printf '%s namespaces="%s" %s\n' "$PRINC" "$NS" "$KEYLINE" > "$TMP/as"
ssh-keygen -Y verify -f "$TMP/as" -I "$PRINC" -n "$NS" -s "$SIG" < "$ORD" >/dev/null 2>&1 || rech "firma invalida, de otra clave o orden modificada"
# 3. Campos obligatorios (solo desde la orden firmada)
g(){ grep -E "^$1=" "$ORD" | head -1 | cut -d= -f2-; }
ID=$(g id); ALC=$(g alcance); SHA=$(g sha256_carga); CAD=$(g caduca_utc); NONCE=$(g nonce); LIM=$(g limites)
for v in "$ID" "$ALC" "$SHA" "$CAD" "$NONCE" "$LIM"; do [ -n "$v" ] || rech "campo obligatorio vacio"; done
echo "$ID" | grep -qE '^[A-Z0-9-]{3,40}$' || rech "id con formato invalido"
# 4. Caducidad (cadenas ISO UTC comparables)
[ "$AHORA" \< "$CAD" ] || rech "orden caducada"
# 5. SHA exacto de la carga
OBSSHA=$(shasum -a 256 "$CARGA" | awk '{print $1}'); [ "$OBSSHA" = "$SHA" ] || rech "SHA de la carga distinto del firmado"
# 6. Alcance: la ruta de destino debe estar bajo el alcance firmado, sin escapes
case "$DEST" in *..*|/*) rech "ruta de destino sospechosa";; esac
case "$DEST" in "$ALC"*) :;; *) rech "ruta fuera del alcance firmado";; esac
# 7. Duplicada / reusada (id o nonce ya registrados)
if grep -qE "^$ID	|	$NONCE(	|$)" "$REG"; then rech "orden duplicada o nonce reutilizado"; fi
echo "ACEPTADA: id=$ID alcance=$ALC caduca=$CAD limites=$LIM"; exit 0
