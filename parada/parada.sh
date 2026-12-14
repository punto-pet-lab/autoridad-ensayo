#!/bin/bash
# Interruptor de parada de emergencia (T8). La referencia refs/locks/PARADA en el remoto significa PARAR.
# parar REMOTO | reanudar REMOTO | estado REMOTO (exit 1 si hay parada) | vigilar REMOTO MAX_S (cada 5 s; exit 1 al detectar; exit 0 si pasa MAX_S sin parada)
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; git init -q "$W"; G="git -C $W -c user.name=lab -c user.email=lab@lab.invalid"
case "$1" in
 parar) T=$($G mktree </dev/null); C=$($G commit-tree "$T" -m "PARADA $(date -u +%FT%TZ)"); $G push -q "$2" "+$C:refs/locks/PARADA";;
 reanudar) $G push -q "$2" ":refs/locks/PARADA";;
 estado) git ls-remote "$2" refs/locks/PARADA | grep -q . && { echo "PARADA"; exit 1; } || echo "SIN PARADA";;
 vigilar) E=0; while [ $E -lt "$3" ]; do git ls-remote "$2" refs/locks/PARADA | grep -q . && { echo "PARADA detectada a los ${E}s"; exit 1; }; sleep 5; E=$((E+5)); done; echo "sin parada"; exit 0;;
esac
