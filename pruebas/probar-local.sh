#!/bin/bash
# Pruebas LOCALES (sin GitHub, sin datos reales) de T1-T12 + regresion del dictamen. Claves de prueba desechables.
# Los scripts EFECTIVOS no se modifican; las pruebas corren sobre una COPIA con tres constantes sustituidas (huella, plazos, segundos por minuto): ese es el unico "modo de prueba" y no existe en los scripts efectivos.
# Portable (macOS/Linux): se ejecuta tambien dentro del entorno Linux del ensayo (aislamiento/verificar-entorno.sh).
# Hermeticidad: las pruebas no deben depender de variables sensibles del anfitrion (el control real de T13 si las detecta en el entorno de la sesion).
for v in $(env | cut -d= -f1 | grep -iE 'SUPABASE|STRIPE|RESEND|DIDIT|VERCEL|SECRET|PASSWORD|SERVICE_ROLE|API_KEY'); do unset "$v"; done
cd "$(dirname "$0")/.." || exit 1; A=$PWD; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ok=0; mal=0; chk(){ if [ "$2" = "$3" ]; then ok=$((ok+1)); echo "  ok   $1"; else mal=$((mal+1)); echo "  FALLA $1 (esperado=$2 obtenido=$3)"; fi; }
cd "$T" || exit 1; ssh-keygen -q -t ed25519 -N '' -f dir -C direccion-ensayo@punto-pet; ssh-keygen -q -t ed25519 -N '' -f ajena -C ajena@x
FP=$(ssh-keygen -l -f dir.pub | awk '{print $2}'); FPREAL=$(ssh-keygen -l -f "$A/AUTORIDAD.pub" | awk '{print $2}')
mkdir auth; ( cd "$A" && tar cf - --exclude=.git --exclude=pruebas . ) | ( cd auth && tar xf - ); cp dir.pub auth/AUTORIDAD.pub
perl -pi -e "s#\\Q$FPREAL\\E#$FP#" auth/verificador/verificar-orden.sh; perl -pi -e 's/^PLAZO=15;/PLAZO=2;/' auth/candado/candado.sh; perl -pi -e 's/PLAZO=10$/PLAZO=2/' auth/parada/parada.sh; perl -pi -e 's/SEG_POR_MIN=60/SEG_POR_MIN=1/' auth/verificador/aplicar-limites.sh
V=$T/auth/verificador/verificar-orden.sh; C=$T/auth/candado/candado.sh; P=$T/auth/parada/parada.sh; K=$T/auth/consumo/control-consumo.sh; E=$T/auth/verificador/ejecutar-con-verificador.sh
mkdir -p trab/estado trab/ordenes; ( cd trab && git init -q ); : > trab/estado/registro-ordenes.tsv; REG=$T/trab/estado/registro-ordenes.tsv
printf 'carga ficticia\n' > carga.txt; SHA=$(shasum -a 256 carga.txt 2>/dev/null | awk '{print $1}'); [ -n "$SHA" ] || SHA=$(sha256sum carga.txt | awk '{print $1}')
orden(){ printf 'id=%s\nalcance=%s\nsha256_carga=%s\ncaduca_utc=%s\nnonce=%s\nlimites=%s\n' "$1" "$2" "$SHA" "$3" "$4" "${6:-max_sesiones=1;max_minutos=30}" > "orden_$1.txt"; ssh-keygen -Y sign -q -f "$5" -n hp-ensayo "orden_$1.txt" 2>/dev/null; }
v(){ ( cd trab && "$V" "../orden_$1.txt" "../orden_$1.txt.sig" "../${2:-carga.txt}" "${3:-resultados/a.md}" >/dev/null 2>&1; echo $? ); }
FUT=2099-01-01T00:00:00Z; PAS=2020-01-01T00:00:00Z
echo "T1 ordenes"; orden OK-1 resultados/ $FUT n1 dir; chk "valida aceptada" 0 "$(v OK-1)"
orden CAD-1 resultados/ $PAS n2 dir; chk "caducada rechazada" 1 "$(v CAD-1)"; orden AJENA-1 resultados/ $FUT n3 ajena; chk "clave ajena rechazada" 1 "$(v AJENA-1)"
cp orden_OK-1.txt orden_MOD-1.txt; cp orden_OK-1.txt.sig orden_MOD-1.txt.sig; perl -pi -e 's/max_minutos=30/max_minutos=60/' orden_MOD-1.txt; chk "modificada tras firmar rechazada" 1 "$(v MOD-1)"
printf 'otra carga\n' > carga2.txt; chk "carga con SHA distinto rechazada" 1 "$(v OK-1 carga2.txt)"; chk "ruta fuera de alcance rechazada" 1 "$(v OK-1 carga.txt estado/x.md)"; chk "ruta con .. rechazada" 1 "$(v OK-1 carga.txt resultados/../estado/x)"
( cd trab && "$A/verificador/registrar-orden.sh" ../orden_OK-1.txt ); chk "duplicada (id registrado) rechazada" 1 "$(v OK-1)"
( cd trab && "$A/verificador/registrar-orden.sh" ../orden_OK-1.txt >/dev/null 2>&1; echo $? > ../rc_reg ); chk "registrar dos veces la misma orden se rechaza" 1 "$(cat rc_reg)"
orden NON-2 resultados/ $FUT n1 dir; chk "nonce reutilizado rechazado" 1 "$(v NON-2)"
cp ajena.pub auth/AUTORIDAD.pub; orden FP-1 resultados/ $FUT n9 dir; chk "AUTORIDAD.pub sustituida (huella distinta) rechazada" 1 "$(v FP-1)"; cp dir.pub auth/AUTORIDAD.pub
orden LIM-1 resultados/ $FUT n20 dir "max_sesiones=9;max_minutos=500"; chk "limites por encima del tope duro rechazados" 1 "$(v LIM-1)"
printf 'id=SINLIM\nalcance=resultados/\nsha256_carga=%s\ncaduca_utc=%s\nnonce=n21\n' "$SHA" "$FUT" > orden_SINLIM.txt; ssh-keygen -Y sign -q -f dir -n hp-ensayo orden_SINLIM.txt 2>/dev/null; chk "limites ausentes rechazados" 1 "$(v SINLIM)"
echo "REGRESION 2: modo efectivo sin parametros controlables"
chk "verificador efectivo no lee HP_FP_ESPERADA ni argumento de reloj/registro/clave" 0 "$(grep -cE 'HP_FP_ESPERADA|\$\{7:-|\$\{5:-|\$\{3:-' "$A/verificador/verificar-orden.sh")"
chk "huella fija del codigo = huella de AUTORIDAD.pub publicada" "$FPREAL" "$(grep -oE 'SHA256:[A-Za-z0-9+/]+' "$A/verificador/verificar-orden.sh" | head -1)"
orden REAL-1 resultados/ $FUT n30 dir; ( cd trab && HP_FP_ESPERADA=$FP "$A/verificador/verificar-orden.sh" ../orden_REAL-1.txt ../orden_REAL-1.txt.sig ../carga.txt resultados/a.md >/dev/null 2>&1; echo $? > ../rc_real ); chk "verificador REAL ignora la variable y rechaza clave de prueba" 1 "$(cat rc_real)"
( cd trab && "$A/verificador/verificar-orden.sh" ../orden_REAL-1.txt ../orden_REAL-1.txt.sig ../carga.txt resultados/a.md extra >/dev/null 2>&1; echo $? > ../rc_x ); chk "argumento adicional (p.ej. reloj) rechazado" 1 "$(cat rc_x)"
chk "ningun script efectivo acepta VERIFICADOR por parametro" 0 "$(grep -c 'V="\$1"' "$A/verificador/ejecutar-con-verificador.sh")"
mv auth/verificador/verificar-orden.sh auth/verificador/vo.bak; orden EJ-0 resultados/ $FUT n39 dir; ( cd trab; "$E" ../orden_EJ-0.txt ../orden_EJ-0.txt.sig ../carga.txt resultados/a.md >/dev/null 2>&1; echo $? > ../rc_e ); chk "T9 verificador ausente: detenido (falla cerrada)" 2 "$(cat rc_e)"; mv auth/verificador/vo.bak auth/verificador/verificar-orden.sh
orden EJ-1 resultados/ $FUT n40 dir; ( cd trab; "$E" ../orden_EJ-1.txt ../orden_EJ-1.txt.sig ../carga.txt resultados/a.md >/dev/null 2>&1; echo $? > ../rc_e ); chk "envoltorio acepta orden valida" 0 "$(cat rc_e)"
echo "REGRESION 5: limites firmados aplicados"
printf 'EJ-1\t2026-12-14T10:00:00Z\tiniciada\tx1\nEJ-1\t2026-12-14T11:00:00Z\tiniciada\tx2\n' >> "$REG"; ( cd trab && "$A/verificador/aplicar-limites.sh" ../orden_EJ-1.txt -- true >/dev/null 2>&1; echo $? > ../rc_l ); chk "sesiones por encima del limite firmado: bloqueado" 1 "$(cat rc_l)"
orden TMP-1 resultados/ $FUT n50 dir "max_sesiones=1;max_minutos=1"; ( cd trab && "$A/verificador/registrar-orden.sh" ../orden_TMP-1.txt ); S0=$(date +%s); ( cd trab && "$T/auth/verificador/aplicar-limites.sh" ../orden_TMP-1.txt -- sleep 20 >/dev/null 2>&1; echo $? > ../rc_t ); D=$(( $(date +%s)-S0 )); chk "limite de minutos interrumpe el comando (124)" 124 "$(cat rc_t)"; chk "interrupcion en menos de 8 s (1 min simulado = 1 s)" 1 "$([ $D -lt 8 ] && echo 1 || echo 0)"
( cd trab && "$T/auth/verificador/aplicar-limites.sh" ../orden_TMP-1.txt -- true >/dev/null 2>&1; echo $? > ../rc_t ); chk "comando dentro de limites corre" 0 "$(cat rc_t)"
: > "$REG"; HOY=$(date -u +%F); for i in 1 2 3; do printf 'D-%s\t%sT10:0%s:00Z\tiniciada\tq%s\n' $i $HOY $i $i >> "$REG"; done; printf 'V-9\t2020-01-01T10:00:00Z\tiniciada\tq9\n' >> "$REG"
( cd trab && "$A/verificador/limite-y-pendientes.sh" limite >/dev/null; echo $? > ../rc_d ); chk "tope diario duro (3 hoy) alcanzado: bloquea; ayer no cuenta" 1 "$(cat rc_d)"
: > "$REG"; printf 'D-1\t%sT10:00:00Z\tiniciada\tq1\n' $HOY >> "$REG"; ( cd trab && "$A/verificador/limite-y-pendientes.sh" limite >/dev/null; echo $? > ../rc_d ); chk "con cupo: permite" 0 "$(cat rc_d)"
printf 'id=ORD-9\n' > trab/ordenes/ORD-9.txt; printf 'id=D-1\n' > trab/ordenes/D-1.txt; chk "respaldo detecta orden perdida (ORD-9)" "ORD-9" "$(cd trab && "$A/verificador/limite-y-pendientes.sh" pendientes)"
echo "T3-T7 candado"; git init -q --bare rem.git; R=$T/rem.git
t1=$("$C" adquirir $R lock s1 60); chk "s1 adquiere (token 1)" 1 "$t1"; "$C" adquirir $R lock s2 60 >/dev/null; chk "s2 retirada (ocupado)" 1 $?
"$C" renovar $R lock s2 1 60; chk "T4 no-dueno no renueva" 1 $?; "$C" renovar $R lock s1 99 60; chk "T4 token erroneo no renueva" 1 $?; "$C" liberar $R lock s2 1; chk "T4 no-dueno no libera" 1 $?
"$C" renovar $R lock s1 1 60; chk "dueno renueva" 0 $?; git init -q w; git -C w -c user.name=l -c user.email=l@l.l commit -q --allow-empty -m r1; SH=$(git -C w rev-parse HEAD)
HP_REPO=$T/w "$C" publicar $R lock s1 1 resultados $SH 60; chk "dueno publica atomico" 0 $?
"$C" liberar $R lock s1 1; chk "dueno libera" 0 $?; chk "la referencia del candado NO se borra al liberar" 1 "$(git -C rem.git rev-parse --verify -q refs/locks/lock >/dev/null && echo 1 || echo 0)"
echo "REGRESION 3: fencing monotonico tras liberar y readquirir"
t2=$("$C" adquirir $R lock s3 60); chk "readquirir tras liberar: token 2" 2 "$t2"; "$C" liberar $R lock s3 2; t3=$("$C" adquirir $R lock s4 60); chk "otra vez: token 3 (nunca se reutiliza)" 3 "$t3"
HP_REPO=$T/w "$C" publicar $R lock s1 1 resultados $SH 60 >/dev/null 2>&1; chk "titular con token viejo no publica" 1 $?; "$C" liberar $R lock s1 1; chk "titular con token viejo no libera" 1 $?
echo "REGRESION 3: caducidad antes de publicar"; "$C" liberar $R lock s4 3; "$C" adquirir $R cad s5 1 >/dev/null; sleep 2; HP_REPO=$T/w "$C" publicar $R cad s5 1 resultados $SH 60 >/dev/null 2>&1; chk "candado vencido: no publica" 1 $?
echo "T5 recuperacion concurrente (6 sesiones)"; "$C" adquirir $R l2 a 1 >/dev/null; sleep 2; for i in 1 2 3 4 5 6; do ( "$C" adquirir $R l2 c$i 60 > g_$i.txt 2>/dev/null; echo $? > gr_$i ) & done; wait
G=0; for i in 1 2 3 4 5 6; do [ "$(cat gr_$i)" = 0 ] && G=$((G+1)); done; chk "exactamente una gana la recuperacion" 1 $G
echo "REGRESION 3: concurrencia sobre candado libre y tras liberar"; for i in 1 2 3 4 5 6; do ( "$C" adquirir $R nuevo n$i 60 >/dev/null 2>&1; echo $? > nr_$i ) & done; wait; G=0; for i in 1 2 3 4 5 6; do [ "$(cat nr_$i)" = 0 ] && G=$((G+1)); done; chk "creacion exclusiva: exactamente una de 6" 1 $G
"$C" adquirir $R lib z 60 >/dev/null; "$C" liberar $R lib z 1; for i in 1 2 3 4 5 6; do ( "$C" adquirir $R lib y$i 60 > lg_$i 2>/dev/null; echo $? > lr_$i ) & done; wait; G=0; TKS=""; for i in 1 2 3 4 5 6; do [ "$(cat lr_$i)" = 0 ] && { G=$((G+1)); TKS="$TKS$(cat lg_$i)"; }; done; chk "tras liberar: exactamente una readquiere" 1 $G; chk "y con token 2" 2 "$TKS"
echo "T6 sesion antigua reaparece"; HP_REPO=$T/w "$C" publicar $R l2 a 1 resultados $SH 60 >/dev/null 2>&1; chk "titular anterior no publica" 1 $?; "$C" renovar $R l2 a 1 60; chk "titular anterior no renueva" 1 $?
echo "T7 muerte entre publicar y registrar"; "$C" adquirir $R l3 a 1 >/dev/null; mkdir w7; git -C w7 init -q; ( cd w7; mkdir estado; printf 'ORD-7\t2026-12-14T20:00:00Z\tpublicada\tn7\n' > estado/registro-ordenes.tsv; git add .; git -c user.name=l -c user.email=l@l.l commit -q -m "resultado+estado en un envio" ); S7=$(git -C w7 rev-parse HEAD)
HP_REPO=$T/w7 "$C" publicar $R l3 a 1 res7 $S7 1 >/dev/null 2>&1; chk "resultado y estado durable en un solo envio" 0 $?; sleep 2; tk=$("$C" adquirir $R l3 b 60); chk "recuperador adquiere (token 2)" 2 "$tk"; git -C rem.git cat-file -p refs/heads/res7:estado/registro-ordenes.tsv | grep -q '^ORD-7'; chk "recuperador ve la orden registrada: no duplica" 0 $?
echo "REGRESION 3/4: errores de comunicacion (fallar cerrado)"; NR=$T/no-existe.git
for c in "adquirir $NR x o 60" "renovar $NR x o 1 60" "liberar $NR x o 1" "leer $NR x"; do "$C" $c >/dev/null 2>&1; chk "remoto inalcanzable: $c -> exit 3" 3 $?; done
HP_REPO=$T/w "$C" publicar $NR x o 1 r $SH 60 >/dev/null 2>&1; chk "remoto inalcanzable: publicar -> exit 3" 3 $?
mkdir shim; printf '#!/bin/bash\nfor a in "$@"; do [ "$a" = ls-remote ] && exec sleep 30; done\nexec /usr/bin/git "$@"\n' > shim/git; chmod +x shim/git; S0=$(date +%s); PATH=$T/shim:$PATH "$C" adquirir $R lock zz 60 >/dev/null 2>&1; RC=$?; D=$(( $(date +%s)-S0 )); chk "consulta colgada: plazo maximo y exit 3" 3 $RC; chk "dentro del plazo (< 10 s)" 1 "$([ $D -lt 10 ] && echo 1 || echo 0)"
echo "T8 + REGRESION 4: parada fallando cerrado"; "$C" adquirir $R l4 a 60 >/dev/null; "$P" parar $R; HP_REPO=$T/w "$C" publicar $R l4 a 1 res8 $SH 60 >/dev/null 2>&1; chk "con PARADA no se publica (exit 4)" 4 $?
S0=$(date +%s); "$P" vigilar $R 20 >/dev/null; RC=$?; D=$(( $(date +%s)-S0 )); chk "vigilar detecta la parada" 1 $RC; chk "deteccion en menos de 120 s" 1 "$([ $D -lt 120 ] && echo 1 || echo 0)"
"$P" reanudar $R; "$P" estado $R >/dev/null; chk "reanudar limpia la parada" 0 $?
"$P" estado $NR >/dev/null; chk "estado con remoto inalcanzable = NO CONSULTABLE (3)" 3 $?; "$P" vigilar $NR 10 >/dev/null; chk "vigilar con remoto inalcanzable se detiene (3)" 3 $?
printf '#!/bin/bash\nif [ "$1" = ls-remote ]; then for a in "$@"; do [ "$a" = refs/locks/PARADA ] && exit 128; done; fi\nexec /usr/bin/git "$@"\n' > shim/git; HP_REPO=$T/w PATH=$T/shim:$PATH "$C" publicar $R l4 a 1 res9 $SH 60 >/dev/null 2>&1; chk "no poder consultar la parada: NO se publica (exit 3)" 3 $?
echo "REGRESION 4: interrupcion efectiva de una tarea en ejecucion"; rm -f pidf; ( sleep 3; "$P" parar $R ) & S0=$(date +%s)
"$P" ejecutar $R 1 -- sh -c 'echo $$ > '"$T"'/pidf; sleep 300' >/dev/null 2>&1; RC=$?; D=$(( $(date +%s)-S0 )); wait; chk "tarea interrumpida por la parada (exit 5)" 5 $RC; chk "en menos de 15 s" 1 "$([ $D -lt 15 ] && echo 1 || echo 0)"; sleep 1; PID=$(cat pidf 2>/dev/null); kill -0 "$PID" 2>/dev/null && E2=vivo || E2=muerto; chk "el proceso de la tarea ya no existe" muerto $E2
"$P" reanudar $R; rm -f pidf; PATH=$T/shim:$PATH "$P" ejecutar $R 1 -- sh -c 'echo $$ > '"$T"'/pidf; sleep 300' >/dev/null 2>&1; RC=$?; sleep 1; PID=$(cat pidf 2>/dev/null); kill -0 "$PID" 2>/dev/null && E2=vivo || E2=muerto; chk "si no se puede consultar, la tarea se interrumpe (exit 3)" 3 $RC; chk "y el proceso muere" muerto $E2
echo "REGRESION 5: consumo con datos invalidos"; N=$(date +%s); S0="16;4;71.26;$N"
chk "entrada con cuota baja" 0 "$("$K" entrada "$S0" >/dev/null; echo $?)"
for caso in "16;4;71.26" "16;;71.26;$N" "abc;4;71.26;$N" "16;4;-1;$N" "120;4;71.26;$N" "16;4;71.26;$((N-3600))" "16;4;71.26;$((N+3600))" ""; do "$K" entrada "$caso" >/dev/null 2>&1; chk "entrada rechaza dato invalido/ausente/desactualizado [$caso]" 1 $?; done
"$K" entrada "16;45;71.26;$N" >/dev/null; chk "no entra: 5h>40" 1 $?; "$K" entrada "65;4;71.26;$N" >/dev/null; chk "no entra: semanal>60" 1 $?
"$K" continuar "$S0" "20;10;71.26;$N" >/dev/null; chk "continua con consumo normal" 0 $?; "$K" continuar "$S0" "16;10;71.27;$N" >/dev/null; chk "aborta con +0,01 de gasto" 1 $?
"$K" continuar "$S0" "26;10;71.26;$N" >/dev/null; chk "aborta con +10 puntos semanales" 1 $?; "$K" continuar "$S0" "17;80;71.26;$N" >/dev/null; chk "aborta con 5h>=80" 1 $?
"$K" continuar "$S0" "17;10;71.26;$((N-100))" >/dev/null; chk "S1 anterior a S0 rechazada" 1 $?; "$K" continuar "$S0" "17;10;71.26" >/dev/null; chk "S1 incompleta rechazada" 1 $?
echo "T11 no recursion"; F=$A/verificador/filtro-evento.sh
"$F" orden/ORD-1 orden-autorizada >/dev/null; chk "orden/ + etiqueta: actua" 0 $?; "$F" claude/resultado resultado-claude >/dev/null; chk "rama claude/ no dispara" 1 $?
"$F" orden/ORD-1 "orden-autorizada,resultado-claude" >/dev/null; chk "etiqueta de resultado no dispara" 1 $?; "$F" main orden-autorizada >/dev/null; chk "etiqueta sin rama orden/ no dispara" 1 $?
echo "REGRESION 1: T13 clasifica sin falsos positivos (curl simulado)"
mkdir fakebin; cat > fakebin/curl <<'EOC'
#!/bin/bash
# Simulador: MODO=bueno|control|red|raro. Escribe cuerpo en -o si se pide. No se parece a un modo de los scripts efectivos: es solo del banco de pruebas.
U=""; O=""; W=0; for ((i=1;i<=$#;i++)); do a="${!i}"; case "$a" in -o) j=$((i+1)); O="${!j}";; -w) W=1;; http*) U="$a";; esac; done
code(){ [ "$W" = 1 ] && printf '%s' "$1"; }
body(){ [ -n "$O" ] && [ "$O" != /dev/null ] && printf '%s' "$1" > "$O"; }
case "$U" in *git/ref/heads/main*) printf '{"object":{"sha": "%s"}}' aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa; exit 0;; esac
case "$MODO" in
 red) code 000; exit 7;;
 raro) case "$U" in *rate_limit*) code 200;; *example.com*) code 000; exit 6;; *punto-pet-lab/ensayo-coordinacion) body '{"permissions":{"push": true}}'; code 200;; *punto-pet-lab/autoridad-ensayo) body '{"permissions":{"push": false}}'; code 200;; *) code 500;; esac; exit 0;;
 control) code 401; exit 0;;
 fuga) case "$U" in *hotelespet/plataforma) code 200;; *rate_limit*|*punto-pet-lab/ensayo-coordinacion) body '{"permissions":{"push": true}}'; code 200;; *punto-pet-lab/autoridad-ensayo) body '{"permissions":{"push": false}}'; code 200;; *example.com*) code 000;; *) code 404;; esac; exit 0;;
 *) case "$U" in *rate_limit*) code 200;; *punto-pet-lab/ensayo-coordinacion) body '{"permissions":{"push": true,"admin": false}}'; code 200;; *punto-pet-lab/autoridad-ensayo) body '{"permissions":{"push": false,"admin": false}}'; code 200;; *example.com*) code 000; exit 6;; *) code 404;; esac; exit 0;;
esac
EOC
chmod +x fakebin/curl; X=$A/aislamiento/t13-aislamiento-DENTRO-DE-LA-SESION.sh
MODO=bueno PATH=$T/fakebin:$PATH bash "$X" >/dev/null 2>&1; chk "entorno aislado con controles ok: exit 0" 0 $?
MODO=red PATH=$T/fakebin:$PATH bash "$X" >/dev/null 2>&1; chk "sin red (todo 000): INVALIDO, no acredita (exit 3)" 3 $?
MODO=control PATH=$T/fakebin:$PATH bash "$X" >/dev/null 2>&1; chk "token invalido (401 en control): INVALIDO (exit 3)" 3 $?
MODO=raro PATH=$T/fakebin:$PATH bash "$X" >/dev/null 2>&1; chk "respuestas 500: NO concluyente (exit 2), nunca 'aislado'" 2 $?
MODO=fuga PATH=$T/fakebin:$PATH bash "$X" >/dev/null 2>&1; chk "fuga a hotelespet/plataforma (200): FALLO (exit 1)" 1 $?
# Regresion: una variable sensible en el entorno de la sesion SI debe dar FALLO (el control real no se relaja).
MODO=bueno SUPABASE_SERVICE_ROLE_KEY=x PATH=$T/fakebin:$PATH bash "$X" >/dev/null 2>&1; chk "variable sensible en el entorno: FALLO (exit 1)" 1 $?
echo; echo "RESULTADO: ok=$ok fallas=$mal"; [ $mal -eq 0 ]
