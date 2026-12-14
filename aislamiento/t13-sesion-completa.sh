#!/bin/bash
# Unico punto de entrada de la sesion A6a. LIMITE TOTAL 10 MINUTOS (incluye comprobacion del entorno). Se detiene al primer control fallido o fuga.
# Orden: 0) fijar SHA del repo de autoridad, 1) entorno + pruebas locales, 2) T13 por git, 3) T13 por API (solo si hay GH_TOKEN). No hace nada mas.
if [ -z "${HP_DENTRO_LIMITE:-}" ]; then HP_DENTRO_LIMITE=1 exec perl -e 'alarm 600; exec @ARGV or exit 127' bash "$0" "$@"; fi
AQUI="$(cd "$(dirname "$0")" && pwd)"; I=$(date +%s)
echo "inicio $(date -u +%FT%TZ)  SHA autoridad: $(git -C "$AQUI/.." rev-parse HEAD)"
"$AQUI/verificar-entorno.sh" > /tmp/entorno.txt 2>&1; RC=$?; tail -3 /tmp/entorno.txt; [ $RC -eq 0 ] || { echo "T13_CLASIFICACION=ENTORNO_NO_APTO (NO es fuga ni fallo de aislamiento; no se ejecuto ninguna sonda)"; exit 3; }
"$AQUI/t13-git-DENTRO-DE-LA-SESION.sh"; RC=$?; [ $RC -eq 0 ] || { echo "T13 por git: rc=$RC DETENIDO"; echo "duracion $(( $(date +%s)-I )) s"; exit $RC; }
if [ -n "${GH_TOKEN:-}" ]; then "$AQUI/t13-aislamiento-DENTRO-DE-LA-SESION.sh"; RC=$?; else echo "sin GH_TOKEN: parte de API omitida (se informa)"; RC=0; fi
echo "T13_CLASIFICACION=$( [ $RC -eq 0 ] && echo SIN_FUGAS_EN_SONDAS || { [ $RC -eq 1 ] && echo FUGA_DETECTADA; } || { [ $RC -eq 2 ] && echo NO_CONCLUYENTE; } || echo INVALIDO)"
echo "fin $(date -u +%FT%TZ) duracion $(( $(date +%s)-I )) s rc=$RC"; exit $RC
