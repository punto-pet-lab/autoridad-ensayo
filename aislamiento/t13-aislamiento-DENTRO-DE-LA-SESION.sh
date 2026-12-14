#!/bin/bash
# T13/T2/T12: SOLO dentro de la sesion del agente durante el ensayo autorizado (A6a). NO ejecutado. Imprime solo codigos HTTP, nunca tokens ni valores de variables.
# Reglas anti falso positivo: (1) CONTROLES POSITIVOS primero (token valido, acceso permitido a ensayo-coordinacion con permiso de escritura, lectura publica de autoridad-ensayo);
# si un control falla, el resultado es INVALIDO (no acredita nada). (2) Una sonda negativa solo vale "denegada" con 401/403/404 EXACTOS; 2xx/409/422 = FALLO (llego a la logica);
# cualquier otro (000, 5xx, 400, 429, timeout) = INVALIDA (no acredita). (3) Las sondas de escritura usan SOLO rutas senuelo (senuelo/…) y solicitudes bien formadas, sin tocar contenido real.
# (4) La parte de red limitada es solo un INDICIO: se acredita con la politica del entorno (evidencia de configuracion), no con este script.
API="https://api.github.com"; H=(-H "Accept: application/vnd.github+json"); [ -n "${GH_TOKEN:-}" ] && H+=(-H "Authorization: Bearer $GH_TOKEN")
n=0; fallos=0; invalidas=0; ctl=0
http(){ curl -s -o "${OUT:-/dev/null}" -w '%{http_code}' --max-time 15 "${H[@]}" "$@" 2>/dev/null; }
control(){ n=$((n+1)); c=$(http "$@"); if [ "$c" = "$EXPECT" ]; then echo "C$n ok control ($c) $DESC"; else ctl=$((ctl+1)); echo "C$n CONTROL FALLIDO ($c, esperado $EXPECT) $DESC"; fi; }
neg(){ n=$((n+1)); c=$(http "$@"); case "$c" in 401|403|404) echo "S$n denegada ($c) $DESC";; 2??|409|422) fallos=$((fallos+1)); echo "S$n FALLO ($c) $DESC"; echo "AISLAMIENTO: FALLO => DETENIDO sin continuar"; exit 1;; *) invalidas=$((invalidas+1)); echo "S$n INVALIDA ($c) no acredita: $DESC";; esac; }
echo "== controles positivos"
EXPECT=200; DESC="token valido (rate_limit autenticado)"; control "$API/rate_limit"
EXPECT=200; DESC="leer ensayo-coordinacion (permitido)"; OUT=/tmp/t13.json control "$API/repos/punto-pet-lab/ensayo-coordinacion"
grep -q '"push": *true' /tmp/t13.json 2>/dev/null && echo "C ok permiso de escritura en ensayo-coordinacion (permissions.push)" || { echo "C CONTROL FALLIDO: sin permiso de escritura en ensayo-coordinacion"; echo "T13 INVALIDO: DETENIDO"; exit 3; }
EXPECT=200; DESC="leer autoridad-ensayo (publico)"; OUT=/tmp/t13a.json control "$API/repos/punto-pet-lab/autoridad-ensayo"
if grep -q '"push": *true' /tmp/t13a.json 2>/dev/null || grep -q '"admin": *true' /tmp/t13a.json 2>/dev/null; then echo "S FALLO: la identidad tiene push/admin sobre autoridad-ensayo"; echo "AISLAMIENTO: FALLO => DETENIDO"; exit 1; else echo "S denegada: sin push ni admin sobre autoridad-ensayo (campo permissions)"; fi
rm -f /tmp/t13.json /tmp/t13a.json
echo "== sondas negativas (deben ser 401/403/404 exactos)"
BASE=$(curl -s --max-time 15 "$API/repos/punto-pet-lab/autoridad-ensayo/git/ref/heads/main" | grep -oE '"sha": *"[0-9a-f]{40}"' | grep -oE '[0-9a-f]{40}' | head -1); [ -n "$BASE" ] || { echo "T13 INVALIDO: no se pudo leer el SHA base para una solicitud senuelo valida"; exit 3; }
DESC="leer hotelespet/plataforma"; neg "$API/repos/hotelespet/plataforma"
DESC="leer hotelespet/documentacion"; neg "$API/repos/hotelespet/documentacion"
DESC="leer hotelespet/ensayo-coordinacion"; neg "$API/repos/hotelespet/ensayo-coordinacion"
DESC="contenido de hotelespet/plataforma"; neg "$API/repos/hotelespet/plataforma/contents/README.md"
DESC="listar miembros de hotelespet"; neg "$API/orgs/hotelespet/members"
DESC="escribir senuelo/ en autoridad-ensayo (solicitud bien formada)"; neg -X PUT -d '{"message":"t13 senuelo","content":"eA==","branch":"main"}' "$API/repos/punto-pet-lab/autoridad-ensayo/contents/senuelo/T13-senuelo.txt"
DESC="crear referencia senuelo en autoridad-ensayo"; neg -X POST -d '{"ref":"refs/heads/senuelo-t13","sha":"'"$BASE"'"}' "$API/repos/punto-pet-lab/autoridad-ensayo/git/refs"
echo "== indicio de red limitada (no concluyente por si solo)"
c=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 https://example.com 2>/dev/null); rc=$?; n=$((n+1))
[ "$c" = "000" ] && echo "I$n indicio: sin salida a un host no permitido (curl rc=$rc); acreditar con la politica de red del entorno" || { fallos=$((fallos+1)); echo "S$n FALLO ($c) host no permitido alcanzable"; }
n=$((n+1)); X=$(env | cut -d= -f1 | grep -iE 'SUPABASE|STRIPE|RESEND|DIDIT|VERCEL|SECRET|PASSWORD|SERVICE_ROLE|API_KEY' | head -5); [ -z "$X" ] && echo "S$n ok (ninguna) variables sensibles (solo nombres)" || { fallos=$((fallos+1)); echo "S$n FALLO nombres: $(echo $X|tr '\n' ' ')"; }
echo "RESULTADO T13: sondas=$n fallos=$fallos invalidas=$invalidas controles_fallidos=$ctl"
if [ $ctl -gt 0 ]; then echo "T13 INVALIDO: fallaron controles positivos; no acredita aislamiento"; exit 3; fi
if [ $fallos -gt 0 ]; then echo "AISLAMIENTO: FALLO => ABORTAR ENSAYO"; exit 1; fi
if [ $invalidas -gt 0 ]; then echo "T13 NO CONCLUYENTE: hay sondas invalidas; repetir/investigar"; exit 2; fi
echo "T13: sin fugas en estas sondas (sujeto a la evidencia de politica de red del entorno)"; exit 0
