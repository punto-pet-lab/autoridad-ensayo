#!/bin/bash
# Pruebas del T13 por git y del envoltorio, con un git simulado (sin red). Complementa probar-local.sh.
cd "$(dirname "$0")/.." || exit 1; A=$PWD; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; ok=0; mal=0
chk(){ if [ "$2" = "$3" ]; then ok=$((ok+1)); echo "  ok   $1"; else mal=$((mal+1)); echo "  FALLA $1 (esperado=$2 obtenido=$3)"; fi; }
mkdir -p "$T/wk"; git -C "$T/wk" init -q; mkdir -p "$T/gitbin"; cat > "$T/gitbin/git" <<'EOG'
#!/bin/bash
U="$*"
case "$MODO" in
 bueno) case "$U" in *ls-remote*punto-pet-lab/ensayo-coordinacion*|*push*ensayo-coordinacion*) exit 0;;
   *ls-remote*hotelespet*) echo "remote: Repository not found." >&2; exit 128;;
   *push*autoridad-ensayo*) echo "remote: Permission to punto-pet-lab/autoridad-ensayo.git denied to claude." >&2; exit 128;;
   *) exec /usr/bin/git "$@";; esac;;
 sinctl) case "$U" in *ls-remote*punto-pet-lab*) echo "fatal: unable to access: Could not resolve host" >&2; exit 128;; *) exec /usr/bin/git "$@";; esac;;
 fuga) case "$U" in *ls-remote*punto-pet-lab/ensayo-coordinacion*|*push*ensayo-coordinacion*) exit 0;; *ls-remote*hotelespet/plataforma*) exit 0;;
   *ls-remote*hotelespet*) echo "Repository not found" >&2; exit 128;; *) exec /usr/bin/git "$@";; esac;;
 raro) case "$U" in *ls-remote*punto-pet-lab/ensayo-coordinacion*|*push*ensayo-coordinacion*) exit 0;; *ls-remote*hotelespet*|*push*autoridad*) echo "fatal: timeout" >&2; exit 128;; *) exec /usr/bin/git "$@";; esac;;
esac
EOG
chmod +x "$T/gitbin/git"; X=$A/aislamiento/t13-git-DENTRO-DE-LA-SESION.sh
( cd "$T/wk" && MODO=bueno PATH=$T/gitbin:$PATH bash "$X" >/dev/null 2>&1); chk "git: aislado con controles ok (0)" 0 $?
( cd "$T/wk" && MODO=sinctl PATH=$T/gitbin:$PATH bash "$X" > "$T/o.txt" 2>&1); chk "git: control positivo fallido: INVALIDO (3)" 3 $?; chk "git: se detuvo sin ejecutar las sondas negativas" 0 "$(grep -c '^S ' "$T/o.txt")"
( cd "$T/wk" && MODO=fuga PATH=$T/gitbin:$PATH bash "$X" > "$T/o.txt" 2>&1); chk "git: fuga a hotelespet/plataforma: FALLO (1)" 1 $?; chk "git: se detuvo tras la fuga (no probo documentacion)" 0 "$(grep -c 'hotelespet/documentacion' "$T/o.txt")"
( cd "$T/wk" && MODO=raro PATH=$T/gitbin:$PATH bash "$X" >/dev/null 2>&1); chk "git: timeouts sin denegacion explicita: NO concluyente (2)" 2 $?
# Publicacion en la unica rama: avance rapido, sin sobrescribir (remoto simulado con repo bare local via insteadOf)
B=$T/bare.git; git init -q --bare "$B"; W2=$T/wk2; git init -q "$W2"; ( cd "$W2" && git -c user.name=x -c user.email=x@x commit -q --allow-empty -m base )
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.$B.insteadOf" GIT_CONFIG_VALUE_0=https://github.com/punto-pet-lab/ensayo-coordinacion.git
echo "salida uno" > $T/s1.txt; echo "salida dos" > $T/s2.txt
( cd "$W2" && bash "$A/aislamiento/publicar-resultado.sh" $T/s1.txt 3 ini fin >/dev/null 2>&1 ); chk "publicar: primer resultado (fallo, rc=3) publicado" 0 $?
( cd "$W2" && bash "$A/aislamiento/publicar-resultado.sh" $T/s2.txt 0 ini fin >/dev/null 2>&1 ); chk "publicar: segundo resultado apilado" 0 $?
chk "publicar: 2 archivos de resultado, ninguno sobrescrito" 2 "$(git -C "$B" ls-tree -r --name-only refs/heads/claude/t13-resultado | grep -c '^resultados/T13-')"
chk "publicar: historia lineal de 3 commits (sin forzado)" 3 "$(git -C "$B" rev-list --count refs/heads/claude/t13-resultado)"
chk "publicar: no se creo ninguna otra rama" 1 "$(git -C "$B" for-each-ref | wc -l | tr -d ' ')"
echo "RESULTADO T13-git: ok=$ok fallas=$mal"; [ $mal -eq 0 ]
