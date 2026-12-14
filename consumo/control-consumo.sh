#!/bin/bash
# Control presupuestario. Instantaneas en formato  semanal_pct;ventana5h_pct;gasto_adicional_usd
# entrada S0 | continuar S0 S1 -> exit 0 = entrar/continuar; exit 1 = NO ENTRAR / ABORTAR (imprime motivo)
# Entrada: 5h<=40 y semanal<=60. Aborto: gasto>S0, semanal>=S0+10, 5h>=80.
f(){ echo "$1" | cut -d';' -f$2; }
ge(){ awk -v a="$1" -v b="$2" 'BEGIN{exit !(a>=b)}'; }; gt(){ awk -v a="$1" -v b="$2" 'BEGIN{exit !(a>b)}'; }
case "$1" in
 entrada) S=$(f "$2" 1); V=$(f "$2" 2); gt "$V" 40 && { echo "NO ENTRAR: ventana 5h $V>40"; exit 1; }; gt "$S" 60 && { echo "NO ENTRAR: semanal $S>60"; exit 1; }; echo "ENTRAR";;
 continuar) S0=$(f "$2" 1); G0=$(f "$2" 3); S1=$(f "$3" 1); V1=$(f "$3" 2); G1=$(f "$3" 3)
   gt "$G1" "$G0" && { echo "ABORTAR: gasto adicional aumento ($G0 -> $G1)"; exit 1; }
   ge "$S1" "$(awk -v a="$S0" 'BEGIN{print a+10}')" && { echo "ABORTAR: semanal +10 puntos ($S0 -> $S1)"; exit 1; }
   ge "$V1" 80 && { echo "ABORTAR: ventana 5h >= 80 ($V1)"; exit 1; }; echo "CONTINUAR";;
 *) exit 2;;
esac
