# Funciones comunes (se "source"). Sin variables de entorno ni parametros que cambien huella, reloj, registro ni verificador.
sha(){ if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi; }
conplazo(){ s=$1; shift; if command -v timeout >/dev/null 2>&1; then timeout "$s" "$@"; else perl -e 'alarm shift; exec @ARGV or exit 127' "$s" "$@"; fi; }
