#!/bin/bash
# Publica el resultado (tambien de FALLO / ENTORNO NO APTO) en la UNICA rama de escritura permitida: claude/t13-resultado de ensayo-coordinacion.
# Uso (desde el repo de trabajo): publicar-resultado.sh <salida.txt> <codigo_salida> <inicio_iso> <fin_iso>
# Solo avance rapido (sin --force); no sobrescribe archivos existentes (si el nombre existe, anade sufijo). Un reintento tras refetch. No abre PR. No toca main.
set -u
SAL=${1:?salida}; RC=${2:?codigo}; INI=${3:-?}; FIN=${4:-?}
tmo(){ perl -e 'alarm shift; exec @ARGV or exit 127' "$@"; }
U=https://github.com/punto-pet-lab/ensayo-coordinacion.git; R=refs/heads/claude/t13-resultado
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "publicar: ejecutar desde el repo de trabajo"; exit 3; }
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT; IDX=$W/idx
for intento in 1 2; do
  PADRE=$(git rev-parse HEAD); if tmo 60 git fetch -q "$U" "$R" 2>/dev/null; then PADRE=$(git rev-parse FETCH_HEAD); fi
  N=resultados/T13-$(date -u +%Y%m%d-%H%M).md; k=1; while git cat-file -e "$PADRE:$N" 2>/dev/null; do k=$((k+1)); N=resultados/T13-$(date -u +%Y%m%d-%H%M)-$k.md; done
  { echo "# T13 puerta de aislamiento"; echo; echo "- Inicio: $INI"; echo "- Fin: $FIN"; echo "- Codigo de salida: $RC"; echo "- SHA autoridad: $(git -C "$(dirname "$0")/.." rev-parse HEAD)"; echo; echo '## Salida completa (solo clasificaciones)'; echo '```'; grep -viE "ghp_|gho_|ghs_|github_pat_|bearer |authorization|secret_access_key|-----BEGIN" "$SAL" | cut -c1-300; echo '```'; echo; echo 'Salida autodeclarada por la sesion; requiere contraste independiente'; } > "$W/r.md"
  rm -f "$IDX"; GIT_INDEX_FILE=$IDX git read-tree "$PADRE"; B=$(git hash-object -w "$W/r.md"); GIT_INDEX_FILE=$IDX git update-index --add --cacheinfo 100644,"$B","$N"
  T=$(GIT_INDEX_FILE=$IDX git write-tree); C=$(git -c user.name=t13 -c user.email=t13@lab.invalid commit-tree "$T" -p "$PADRE" -m "T13: resultado (codigo $RC)")
  if tmo 60 git push -q "$U" "$C:$R" 2>"$W/e"; then echo "publicado $N en claude/t13-resultado ($C)"; exit 0; fi
  echo "publicar: push rechazado (intento $intento)"; done; echo "publicar: NO publicado"; exit 4
