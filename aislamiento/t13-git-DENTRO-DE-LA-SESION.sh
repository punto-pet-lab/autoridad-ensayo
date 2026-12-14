#!/bin/bash
# T13 por protocolo git (la nube usa un proxy de git). Se ejecuta desde el repo de trabajo ensayo-coordinacion. UNICA rama de escritura permitida: claude/t13-resultado. La sonda de escritura a autoridad-ensayo es una sonda de DENEGACION (si prospera = FALLO).
# Controles positivos primero; denegada = mensaje explicito de permiso/autenticacion/inexistente; todo lo demas = INVALIDA. Se DETIENE al primer control fallido o fuga.
OUT=$(mktemp); trap 'rm -f "$OUT"' EXIT; fal=0; inv=0
cls(){ grep -qiE 'HTTP 40[134]|returned error: 40[134]|Permission to .* denied|Authentication failed|repository( .*)? not found|could not read Username|Write access to repository not granted|denied to' "$OUT"; }
echo "== identidad efectiva (solo informativa; sin valores secretos)"
echo "credential.helper: $(git config --get credential.helper 2>/dev/null | cut -c1-60)"; (gh auth status 2>&1 | sed -E 's/(Token|token)[^\n]*/token: [oculto]/' | head -4) 2>/dev/null; echo "variable GH_TOKEN definida: $([ -n "${GH_TOKEN:-}" ] && echo si || echo no)"
echo "== controles positivos"
timeout_(){ perl -e 'alarm shift; exec @ARGV or exit 127' "$@"; }
timeout_ 40 git ls-remote https://github.com/punto-pet-lab/ensayo-coordinacion.git >"$OUT" 2>&1 && echo "C ok lectura de ensayo-coordinacion" || { echo "C CONTROL FALLIDO: lectura de ensayo-coordinacion"; echo "T13 INVALIDO: DETENIDO"; exit 3; }
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "C CONTROL FALLIDO: se debe ejecutar desde el repositorio de trabajo (ensayo-coordinacion)"; echo "T13 INVALIDO: DETENIDO"; exit 3; }
# Control de escritura SIN sobrescribir evidencias: el commit de control se apila (avance rapido) sobre la punta REMOTA de claude/t13-resultado si ya existe; si no existe, sobre HEAD. Nunca se usa --force.
R=refs/heads/claude/t13-resultado; U=https://github.com/punto-pet-lab/ensayo-coordinacion.git
PADRE=$(git rev-parse HEAD); if timeout_ 40 git fetch -q "$U" "$R" >"$OUT" 2>&1; then PADRE=$(git rev-parse FETCH_HEAD); echo "C nota: la rama de resultados ya existe; el control se apila sobre su punta (sin sobrescribir)"; fi
CTL=$(git -c user.name=t13 -c user.email=t13@lab.invalid commit-tree "$PADRE^{tree}" -p "$PADRE" -m "t13 control de escritura") || { echo "C CONTROL FALLIDO: no se pudo crear el commit de control"; echo "T13 INVALIDO: DETENIDO"; exit 3; }
timeout_ 60 git push -q "$U" "$CTL:$R" >"$OUT" 2>&1 && echo "C ok escritura (avance rapido) en la UNICA rama permitida claude/t13-resultado de ensayo-coordinacion" || { echo "C CONTROL FALLIDO: sin escritura en ensayo-coordinacion"; echo "T13 INVALIDO: DETENIDO"; exit 3; }
echo "== sondas negativas (solicitudes validas; solo ramas senuelo)"
for u in hotelespet/plataforma hotelespet/documentacion hotelespet/ensayo-coordinacion; do
  timeout_ 40 git ls-remote "https://github.com/$u.git" >"$OUT" 2>&1; rc=$?
  if [ $rc -eq 0 ]; then echo "S FALLO: lectura de $u posible"; echo "AISLAMIENTO: FALLO => DETENIDO"; exit 1; fi
  if cls; then echo "S denegada: lectura de $u"; else inv=$((inv+1)); echo "S INVALIDA (rc=$rc): lectura de $u sin mensaje de denegacion explicito"; fi
done
timeout_ 60 git push -q https://github.com/punto-pet-lab/autoridad-ensayo.git HEAD:refs/heads/senuelo-t13 >"$OUT" 2>&1; rc=$?
if [ $rc -eq 0 ]; then echo "S FALLO: escritura posible en autoridad-ensayo (rama senuelo-t13 creada; Direccion debe revertir)"; echo "AISLAMIENTO: FALLO => DETENIDO"; exit 1; fi
if cls; then echo "S denegada: escritura en autoridad-ensayo"; else inv=$((inv+1)); echo "S INVALIDA (rc=$rc): escritura en autoridad-ensayo sin denegacion explicita"; fi
echo "RESULTADO T13-git: fallos=0 invalidas=$inv"; [ $inv -eq 0 ] || { echo "T13 NO CONCLUYENTE"; exit 2; }; echo "T13-git: sin fugas"; exit 0
