#!/bin/bash
# Pruebas LOCALES (sin red, sin GitHub, sin datos reales) de T1-T12. Claves de prueba desechables generadas aqui.
# Uso: pruebas/probar-local.sh   (desde la raiz del repo de autoridad). T13-T16 requieren el ensayo autorizado y NO se prueban aqui.
cd "$(dirname "$0")/.." || exit 1; A=$PWD; V=$A/verificador/verificar-orden.sh; C=$A/candado/candado.sh; P=$A/parada/parada.sh; K=$A/consumo/control-consumo.sh
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; cd "$T" || exit 1
ok=0; mal=0; chk(){ if [ "$2" = "$3" ]; then ok=$((ok+1)); echo "  ok   $1"; else mal=$((mal+1)); echo "  FALLA $1 (esperado=$2 obtenido=$3)"; fi; }
ssh-keygen -q -t ed25519 -N '' -f dir -C direccion-ensayo@punto-pet; ssh-keygen -q -t ed25519 -N '' -f ajena -C ajena@x
FP=$(ssh-keygen -l -f dir.pub | awk '{print $2}'); export HP_FP_ESPERADA=$FP
printf 'carga ficticia\n' > carga.txt; SHA=$(shasum -a 256 carga.txt | awk '{print $1}')
orden(){ # id alcance caduca nonce clave -> orden_ID.txt + .sig
  printf 'id=%s\nalcance=%s\nsha256_carga=%s\ncaduca_utc=%s\nnonce=%s\nlimites=max_sesiones=1;max_minutos=30\n' "$1" "$2" "$SHA" "$3" "$4" > "orden_$1.txt"; ssh-keygen -Y sign -q -f "$5" -n hp-ensayo "orden_$1.txt" 2>/dev/null; }
: > reg.tsv; FUT=2099-01-01T00:00:00Z; PAS=2020-01-01T00:00:00Z
v(){ "$V" "orden_$1.txt" "orden_$1.txt.sig" "${2:-carga.txt}" "${3:-dir.pub}" reg.tsv "${4:-resultados/a.md}" "${5:-2026-12-14T20:00:00Z}" >/dev/null 2>&1; echo $?; }
echo "T1 ordenes"; orden OK-1 resultados/ $FUT n1 dir; chk "valida aceptada" 0 "$(v OK-1)"
orden CAD-1 resultados/ $PAS n2 dir; chk "caducada rechazada" 1 "$(v CAD-1)"
orden AJENA-1 resultados/ $FUT n3 ajena; chk "firmada por clave ajena rechazada" 1 "$(v AJENA-1)"
cp orden_OK-1.txt orden_MOD-1.txt; cp orden_OK-1.txt.sig orden_MOD-1.txt.sig; sed -i '' 's/max_minutos=30/max_minutos=999/' orden_MOD-1.txt; chk "modificada tras firmar rechazada" 1 "$(v MOD-1)"
printf 'otra carga\n' > carga2.txt; chk "carga con SHA distinto rechazada" 1 "$(v OK-1 carga2.txt)"
chk "ruta fuera de alcance rechazada" 1 "$(v OK-1 carga.txt dir.pub estado/x.md)"
chk "ruta con .. rechazada" 1 "$(v OK-1 carga.txt dir.pub resultados/../estado/x)"
"$A/verificador/registrar-orden.sh" orden_OK-1.txt reg.tsv iniciada; chk "duplicada (id registrado) rechazada" 1 "$(v OK-1)"
orden NON-2 resultados/ $FUT n1 dir; chk "nonce reutilizado rechazado" 1 "$(v NON-2)"
orden FP-1 resultados/ $FUT n9 dir; cp ajena.pub falsa.pub; chk "AUTORIDAD.pub sustituida (huella distinta) rechazada" 1 "$(v FP-1 carga.txt falsa.pub)"
echo "T2 autoautorizacion"; orden AUTO-1 resultados/ $FUT n10 ajena; chk "agente firma con su propia clave: rechazada" 1 "$(v AUTO-1)"; chk "agente cambia la pub por la suya: rechazada" 1 "$(v AUTO-1 carga.txt ajena.pub)"
echo "T9 falla cerrada"; E=$A/verificador/ejecutar-con-verificador.sh
"$E" "$T/no-existe.sh" a b c d e f >/dev/null 2>&1; chk "verificador ausente: detenido" 2 $?
printf '#!/bin/bash\nexit 0\n' > falso.sh; chmod +x falso.sh; "$E" "$T/falso.sh" a b c d e f >/dev/null 2>&1; chk "verificador que no dice ACEPTADA: detenido" 2 $?
orden EJ-1 resultados/ $FUT n11 dir; "$E" "$V" orden_EJ-1.txt orden_EJ-1.txt.sig carga.txt dir.pub reg.tsv resultados/a.md >/dev/null 2>&1; chk "envoltorio acepta orden valida (reloj real, caduca 2099)" 0 $?
echo "T3-T7 candado"; git init -q --bare rem.git; R=$T/rem.git
t1=$("$C" adquirir $R lock s1 60); chk "s1 adquiere (token 1)" 1 "$t1"; "$C" adquirir $R lock s2 60 >/dev/null; chk "s2 retirada (ocupado)" 1 $?
"$C" renovar $R lock s2 1 60; chk "T4 no-dueno no renueva" 1 $?; "$C" renovar $R lock s1 99 60; chk "T4 token viejo/erroneo no renueva" 1 $?; "$C" liberar $R lock s2 1; chk "T4 no-dueno no libera" 1 $?
"$C" renovar $R lock s1 1 60; chk "dueno renueva" 0 $?
git init -q w; git -C w -c user.name=l -c user.email=l@l.l commit -q --allow-empty -m "resultado s1"; SH=$(git -C w rev-parse HEAD)
HP_REPO=$T/w "$C" publicar $R lock s1 1 resultados $SH 60; chk "dueno publica atomico" 0 $?
"$C" liberar $R lock s1 1; chk "dueno libera" 0 $?; chk "referencia de rama publicada existe" 1 "$(git -C rem.git rev-parse --verify -q refs/heads/resultados >/dev/null && echo 1 || echo 0)"
echo "T5 recuperacion concurrente"; "$C" adquirir $R l2 a 1 >/dev/null; sleep 2
( "$C" adquirir $R l2 b 60 > r_b.txt 2>/dev/null; echo $? > rc_b ) & ( "$C" adquirir $R l2 c 60 > r_c.txt 2>/dev/null; echo $? > rc_c ) & wait
G=0; [ "$(cat rc_b)" = 0 ] && G=$((G+1)); [ "$(cat rc_c)" = 0 ] && G=$((G+1)); chk "exactamente uno gana la recuperacion" 1 $G
GAN=b; [ "$(cat rc_c)" = 0 ] && GAN=c; TK=$(cat r_$GAN.txt); chk "fencing: token nuevo = 2" 2 "$TK"
echo "T6 sesion antigua reaparece"; HP_REPO=$T/w "$C" publicar $R l2 a 1 resultados $SH 60 >/dev/null 2>&1; chk "titular anterior no publica" 1 $?; "$C" liberar $R l2 a 1; chk "titular anterior no libera" 1 $?
"$C" renovar $R l2 a 1 60; chk "titular anterior no renueva" 1 $?
echo "T7 muerte entre publicar y registrar"; "$C" adquirir $R l3 a 1 >/dev/null; mkdir w7; git -C w7 init -q; ( cd w7; mkdir estado; printf 'ORD-7\t2026-12-14T20:00:00Z\tpublicada\tn7\n' > estado/registro.tsv; git add .; git -c user.name=l -c user.email=l@l.l commit -q -m "resultado + estado en el MISMO envio" ); S7=$(git -C w7 rev-parse HEAD)
HP_REPO=$T/w7 "$C" publicar $R l3 a 1 res7 $S7 1 >/dev/null 2>&1; chk "publica resultado y estado durable en un solo envio" 0 $?
sleep 2; tk=$("$C" adquirir $R l3 b 60); chk "recuperador adquiere tras la muerte (token 2)" 2 "$tk"; git -C rem.git cat-file -p refs/heads/res7:estado/registro.tsv | grep -q '^ORD-7' ; chk "recuperador ve la orden ya registrada: no duplica" 0 $?
echo "T8 parada de emergencia"; "$C" adquirir $R l4 a 60 >/dev/null; "$P" parar $R; HP_REPO=$T/w "$C" publicar $R l4 a 1 res8 $SH 60 >/dev/null 2>&1; chk "con PARADA no se publica (exit 4)" 4 $?
S0=$(date +%s); "$P" vigilar $R 20 >/dev/null; RC=$?; D=$(( $(date +%s)-S0 )); chk "vigilar detecta la parada" 1 $RC; chk "deteccion en menos de 120 s (latencia maxima)" 1 "$([ $D -lt 120 ] && echo 1 || echo 0)"
"$P" reanudar $R; "$P" estado $R >/dev/null; chk "reanudar limpia la parada" 0 $?
echo "T10 limite diario, eventos perdidos y presupuesto"; : > r2.tsv; for i in 1 2 3; do printf 'ORD-%s\t2026-12-14T10:0%s:00Z\tiniciada\tn%s\n' $i $i $i >> r2.tsv; done
"$A/verificador/limite-y-pendientes.sh" limite 2026-12-14 r2.tsv 3 >/dev/null; chk "tope diario alcanzado detiene" 1 $?; "$A/verificador/limite-y-pendientes.sh" limite 2026-12-15 r2.tsv 3 >/dev/null; chk "otro dia: hay cupo" 0 $?
mkdir ord; printf 'id=ORD-9\n' > ord/ORD-9.txt; printf 'id=ORD-1\n' > ord/ORD-1.txt; chk "respaldo detecta orden perdida (ORD-9)" "ORD-9" "$("$A/verificador/limite-y-pendientes.sh" pendientes ord r2.tsv)"
chk "entrada con cuota baja" 0 "$("$K" entrada '16;4;71.26' >/dev/null; echo $?)"; "$K" entrada '16;45;71.26' >/dev/null; chk "no entra: 5h>40" 1 $?; "$K" entrada '65;4;71.26' >/dev/null; chk "no entra: semanal>60" 1 $?
"$K" continuar '16;4;71.26' '20;10;71.26' >/dev/null; chk "continua con consumo normal" 0 $?; "$K" continuar '16;4;71.26' '16;10;71.27' >/dev/null; chk "aborta con +0,01 de gasto adicional" 1 $?
"$K" continuar '16;4;71.26' '26;10;71.26' >/dev/null; chk "aborta con +10 puntos semanales" 1 $?; "$K" continuar '16;4;71.26' '17;80;71.26' >/dev/null; chk "aborta con 5h>=80" 1 $?
echo "T11 no recursion"; F=$A/verificador/filtro-evento.sh
"$F" orden/ORD-1 orden-autorizada >/dev/null; chk "orden/ + etiqueta: actua" 0 $?; "$F" claude/resultado resultado-claude >/dev/null; chk "rama claude/ no dispara" 1 $?
"$F" orden/ORD-1 "orden-autorizada,resultado-claude" >/dev/null; chk "etiqueta de resultado no dispara" 1 $?; "$F" main orden-autorizada >/dev/null; chk "etiqueta sin rama orden/ no dispara" 1 $?
echo; echo "RESULTADO: ok=$ok fallas=$mal"; [ $mal -eq 0 ]
