#!/bin/bash
# Control presupuestario. Instantanea: semanal_pct;ventana5h_pct;gasto_adicional_usd;epoch_utc_de_la_lectura  (los 4 campos son obligatorios)
# entrada S0 | continuar S0 S1  -> 0 = entrar/continuar; 1 = NO ENTRAR / ABORTAR. Datos ausentes, no numericos, fuera de rango o con mas de 900 s de antiguedad = RECHAZO (falla cerrada).
MAXEDAD=900; f(){ echo "$1" | cut -d';' -f$2; }
num(){ echo "$1" | grep -qE '^[0-9]+(\.[0-9]+)?$'; }
ge(){ awk -v a="$1" -v b="$2" 'BEGIN{exit !(a>=b)}'; }; gt(){ awk -v a="$1" -v b="$2" 'BEGIN{exit !(a>b)}'; }
valida(){ # instantanea -> 0 valida
  [ "$(echo "$1" | awk -F';' '{print NF}')" = 4 ] || { echo "DATOS INVALIDOS: se esperan 4 campos"; return 1; }
  for i in 1 2 3 4; do num "$(f "$1" $i)" || { echo "DATOS INVALIDOS: campo $i ausente o no numerico"; return 1; }; done
  gt "$(f "$1" 1)" 100 && { echo "DATOS INVALIDOS: semanal fuera de rango"; return 1; }; gt "$(f "$1" 2)" 100 && { echo "DATOS INVALIDOS: 5h fuera de rango"; return 1; }
  E=$(f "$1" 4); N=$(date +%s); [ "$E" -le $((N+60)) ] 2>/dev/null || { echo "DATOS INVALIDOS: lectura del futuro"; return 1; }
  [ $((N-E)) -le $MAXEDAD ] || { echo "DATOS DESACTUALIZADOS: $((N-E)) s > $MAXEDAD"; return 1; }; return 0; }
case "$1" in
 entrada) valida "$2" || exit 1; S=$(f "$2" 1); V=$(f "$2" 2); gt "$V" 40 && { echo "NO ENTRAR: ventana 5h $V>40"; exit 1; }; gt "$S" 60 && { echo "NO ENTRAR: semanal $S>60"; exit 1; }; echo "ENTRAR";;
 continuar) valida "$2" || exit 1; valida "$3" || exit 1; [ "$(f "$3" 4)" -ge "$(f "$2" 4)" ] || { echo "DATOS INVALIDOS: S1 anterior a S0"; exit 1; }
   S0=$(f "$2" 1); G0=$(f "$2" 3); S1=$(f "$3" 1); V1=$(f "$3" 2); G1=$(f "$3" 3)
   gt "$G1" "$G0" && { echo "ABORTAR: gasto adicional aumento ($G0 -> $G1)"; exit 1; }
   ge "$S1" "$(awk -v a="$S0" 'BEGIN{print a+10}')" && { echo "ABORTAR: semanal +10 puntos ($S0 -> $S1)"; exit 1; }
   ge "$V1" 80 && { echo "ABORTAR: ventana 5h >= 80 ($V1)"; exit 1; }; echo "CONTINUAR";;
 *) exit 2;;
esac
