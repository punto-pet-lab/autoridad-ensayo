#!/bin/bash
# Etapa G, paso 0 (dentro del entorno Linux de destino): comprueba herramientas y que las pruebas locales pasan ALLI. Sin red de GitHub.
fal=0; for c in bash git ssh-keygen perl awk sed grep shasum sha256sum date mktemp curl; do command -v $c >/dev/null 2>&1 && echo "ok  $c" || { echo "falta $c"; case $c in shasum|sha256sum) ;; *) fal=1;; esac; }; done
{ command -v shasum >/dev/null 2>&1 || command -v sha256sum >/dev/null 2>&1; } || { echo "falta SHA-256"; fal=1; }
uname -a | cut -c1-120; [ $fal -eq 0 ] || { echo "ENTORNO INSUFICIENTE: detener"; exit 1; }
"$(cd "$(dirname "$0")/.." && pwd)/pruebas/probar-local.sh" && "$(cd "$(dirname "$0")/.." && pwd)/pruebas/probar-t13-git.sh"
