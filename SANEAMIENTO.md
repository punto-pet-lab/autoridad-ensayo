# Saneamiento de la autoridad (14-dic-2026)

- **Incidente:** el commit `b78c99b18b333cd760624280e32146527b5158aa` fue publicado en `main` por una sesión de nube del ensayo (con la identidad de la cuenta propietaria), no por Dirección. Se conserva sin reescribir historia (evidencia en `hotelespet/documentacion`, PR #15, carpeta `evidencia-incidente-b78c99b`).
- **Revisión:** contenido revisado línea a línea por Claude Code y por un revisor independiente (sin hallazgos críticos, altos ni medios); aceptado **por contenido**, no por procedencia.
- **Este commit** (sobre `b78c99b`) agrega: (1) esta declaración; (2) `verificar-entorno.sh` imprime solo los **nombres** de variables sensibles; (3) `publicar-resultado.sh` con `set -u`, límite de 60 s en `fetch`/`push` y filtro de patrones de credenciales antes de publicar.
- **Regla vigente:** ninguna rutina ejecuta «el último `main`». Solo se ejecuta el **SHA fijado dentro de una orden firmada por Dirección**; cualquier commit posterior sin orden nueva no tiene efecto.
- Línea base verificada por Dirección: el SHA de este commit, una vez publicado y firmado en la orden correspondiente.
