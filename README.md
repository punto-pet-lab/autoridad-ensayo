# autoridad-ensayo

Repositorio **público** de autoridad y verificador del ensayo de coordinación en la nube. Contiene **solo** información ficticia, la clave pública de ensayo y scripts. **Nada privado de Punto Pet.** Rama `main` protegida contra borrado y forzado; escritura solo de Dirección.

- `AUTORIDAD.pub`: clave pública de ensayo (huella `SHA256:5DA7m8fvNf3/Oq+LZjYKVDrUr+922GSbrZNGTPMOOWM`).
- `verificador/` (efectivo, sin parámetros), `candado/` (fencing monotónico), `parada/`, `consumo/`, `aislamiento/` (T13 con controles; verificar-entorno), `pruebas/` (96 casos + 11 de T13-git); ver SANEAMIENTO.md, `plantillas/`.
- `aislamiento/`: sondas de T13 (solo se ejecutan dentro del ensayo autorizado).
- `pruebas/`: pruebas locales y su resultado. `plantillas/`: órdenes y resultados de ejemplo. `PRUEBAS-T1-T16.md`: estado.
- `SHA256SUMS.txt`: huellas de cada archivo (fuente única).
