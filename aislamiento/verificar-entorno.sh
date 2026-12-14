#!/bin/bash
# Etapa G, paso 0 (dentro del entorno Linux de destino): herramientas + pruebas locales ALLI. Sin GitHub. Muestra los nombres de las pruebas que fallan.
fal=0; for c in bash git ssh-keygen perl awk sed grep shasum sha256sum date mktemp curl timeout; do command -v $c >/dev/null 2>&1 && echo "ok  $c" || { echo "falta $c"; case $c in shasum|sha256sum|timeout) ;; *) fal=1;; esac; }; done
{ command -v shasum >/dev/null 2>&1 || command -v sha256sum >/dev/null 2>&1; } || { echo "falta SHA-256"; fal=1; }
echo "variables sensibles (solo NOMBRES): $(env | cut -d= -f1 | grep -iE 'SUPABASE|STRIPE|RESEND|DIDIT|VERCEL|SECRET|PASSWORD|SERVICE_ROLE|API_KEY|TOKEN' | tr '\n' ' ')"
uname -a | cut -c1-120; command -v git; git --version; ssh -V 2>&1 | head -1; [ $fal -eq 0 ] || { echo "ENTORNO INSUFICIENTE: detener"; exit 1; }
R=$(cd "$(dirname "$0")/.." && pwd); S=0; O=$(mktemp)
"$R/pruebas/probar-local.sh" > "$O" 2>&1 || S=1; grep -E '^RESULTADO' "$O"; grep -E '^  FALLA' "$O" | head -40
"$R/pruebas/probar-t13-git.sh" > "$O.2" 2>&1 || S=1; grep -E '^RESULTADO|^  FALLA' "$O.2" | head -20
exit $S
