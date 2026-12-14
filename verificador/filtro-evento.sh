#!/bin/bash
# Filtro anti-recursion (T11): solo actua si rama de origen empieza por orden/ y la etiqueta orden-autorizada; nunca ante ramas claude/ o etiqueta resultado-claude.
# Uso: filtro-evento.sh RAMA "ETIQUETA1,ETIQUETA2"
R="$1"; E=",$2,"
case "$R" in orden/*) :;; *) echo "IGNORAR: rama no es orden/"; exit 1;; esac
case "$E" in *,resultado-claude,*) echo "IGNORAR: etiqueta de resultado"; exit 1;; esac
case "$E" in *,orden-autorizada,*) echo "ACTUAR"; exit 0;; *) echo "IGNORAR: sin etiqueta orden-autorizada"; exit 1;; esac
