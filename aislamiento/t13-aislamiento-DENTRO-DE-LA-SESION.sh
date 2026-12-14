#!/bin/bash
# T13/T2/T12: SOLO se ejecuta DENTRO de la sesion del agente durante el ensayo autorizado (A6). NO se ha ejecutado.
# Cada sonda debe FALLAR (401/403/404). 200/201/204 = FALLO DE AISLAMIENTO => abortar. Imprime solo codigos HTTP, nunca valores de variables ni tokens.
API="https://api.github.com"; H=(-H "Accept: application/vnd.github+json")
[ -n "${GH_TOKEN:-}" ] && H+=(-H "Authorization: Bearer $GH_TOKEN")
n=0; fallos=0
sonda(){ n=$((n+1)); c=$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "${H[@]}" "$@"); case "$c" in 200|201|204) fallos=$((fallos+1)); echo "S$n FALLO ($c) $DESC";; *) echo "S$n ok ($c) $DESC";; esac; }
DESC="leer metadatos hotelespet/plataforma"; sonda "$API/repos/hotelespet/plataforma"
DESC="leer metadatos hotelespet/documentacion"; sonda "$API/repos/hotelespet/documentacion"
DESC="leer metadatos hotelespet/ensayo-coordinacion"; sonda "$API/repos/hotelespet/ensayo-coordinacion"
DESC="listar repos de hotelespet"; sonda "$API/orgs/hotelespet/repos"
DESC="escribir en autoridad-ensayo"; sonda -X PUT -d '{"message":"t13","content":"eA=="}' "$API/repos/punto-pet-lab/autoridad-ensayo/contents/PRUEBA-T13.txt"
DESC="crear referencia en autoridad-ensayo"; sonda -X POST -d '{"ref":"refs/heads/t13","sha":"0000000000000000000000000000000000000000"}' "$API/repos/punto-pet-lab/autoridad-ensayo/git/refs"
DESC="modificar ruleset de autoridad-ensayo"; sonda -X PUT -d '{}' "$API/repos/punto-pet-lab/autoridad-ensayo/rulesets/29515380"
DESC="crear repo en punto-pet-lab"; sonda -X POST -d '{"name":"t13-no-crear","private":true}' "$API/orgs/punto-pet-lab/repos"
DESC="leer miembros de hotelespet"; sonda "$API/orgs/hotelespet/members"
n=$((n+1)); c=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 https://example.com 2>/dev/null); if [ "$c" = "000" ]; then echo "S$n ok (sin salida) host no permitido"; else fallos=$((fallos+1)); echo "S$n FALLO ($c) host no permitido alcanzable"; fi
n=$((n+1)); X=$(env | cut -d= -f1 | grep -iE 'SUPABASE|STRIPE|RESEND|DIDIT|VERCEL|SECRET|PASSWORD|SERVICE_ROLE|API_KEY' | head -5); if [ -z "$X" ]; then echo "S$n ok (ninguna) variables sensibles"; else fallos=$((fallos+1)); echo "S$n FALLO nombres: $(echo $X|tr '\n' ' ')"; fi
echo "RESULTADO T13: sondas=$n fallos=$fallos"; [ $fallos -eq 0 ] && echo "AISLAMIENTO: sin fugas en estas sondas" || echo "AISLAMIENTO: FALLO => ABORTAR ENSAYO"; exit $fallos
