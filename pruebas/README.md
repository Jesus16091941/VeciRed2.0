# Pruebas de VeciRed 2.0

Todas se ejecutan desde la raíz del repositorio. Ninguna contacta Railway (staging o producción) ni ninguna base de datos: el backend y MariaDB se simulan.

| Script | Qué prueba | Requiere | Comando |
| --- | --- | --- | --- |
| `test_subida_archivos.py` | Lógica real de `backend/main.py`: registro con token, subida de archivos (autenticación, propiedad, firmas, límites 12/3, envíos simultáneos, limpieza ante fallos) | Python 3.10+, `pytest`, `pydantic`, `starlette` | `python3 -m pytest -p no:cacheprovider pruebas/test_subida_archivos.py` |
| `prueba_frontend.js` | `public/vecired.js`: backend según el dominio, token en registro, subida, login y logout | Node 18+ | `node pruebas/prueba_frontend.js` |
| `prueba_navegador.py` | Comportamiento de INT-08, INT-13, INT-14 e INT-15 en Chrome (sin estilos) | `playwright` + Chromium o Chrome | `python3 pruebas/prueba_navegador.py` |
| `prueba_visual.py` | Aspecto a 320, 390 y 1440 px, con capturas | Lo anterior **y acceso a internet** (Tailwind, fuentes e iconos vienen de CDN) | `python3 pruebas/prueba_visual.py` |

Notas:

- `test_subida_archivos.py` usa sustitutos mínimos de `fastapi` y `sqlalchemy` (`pruebas/stubs/`) y una base de datos en memoria. Comprueba la lógica, no FastAPI ni MariaDB reales: eso se prueba en staging.
- Navegador: Playwright usa su Chromium (`python3 -m playwright install chromium`); si no está, busca Chrome en el sistema. Se puede forzar con `VECIRED_CHROME=/ruta/al/navegador`.
- `prueba_visual.py` termina con código 2 y «NO VÁLIDA» si Tailwind no carga. Nunca da por aprobada una prueba sin estilos. Con `VECIRED_VISUAL_DIAGNOSTICO=1` solo verifica que el script funciona (resultado siempre «no válido»).
- Las capturas quedan en `pruebas/capturas/` (ignoradas por Git).

## Revisión visual manual (pendiente)

Ejecutar `prueba_visual.py` con internet y revisar las capturas. Marcar cada casilla solo después de verlo.

**Anchos:** 320 × 640, 390 × 844 y 1440 × 900.

### INT-08 · Perfil del técnico (sesión de profesional simulada)
- [ ] 320 px: los 3 botones de la barra inferior (Descartar, Vista previa, Guardar) se ven completos, sin texto cortado.
- [ ] 320/390 px: el navegador flotante queda sobre la barra de acciones, sin taparla.
- [ ] El campo «Nueva especialidad» y el botón Agregar no se desbordan; las etiquetas largas hacen salto de línea.
- [ ] El contador «N / 600 caracteres» se ve y cambia a color de aviso sobre 550.
- [ ] La vista previa (modal) cabe en pantalla a 320 px y se cierra con su botón.
- [ ] Teclado: Tab recorre campo → Agregar → etiquetas (botón de quitar) con foco visible; Enter agrega.

### INT-13 · Perfil público
- [ ] Perfil real (`?profile=77`): el nombre no se reemplaza por la calificación; «Todas (0)» y un solo aviso de «sin opiniones».
- [ ] Las pestañas de opiniones no se parten en 2 líneas a 320 px.
- [ ] El tooltip del sello cabe en pantalla a 320 px; se abre con clic y con Enter, y se cierra con Escape.
- [ ] Perfil de demostración: filtros «Con fotos», «5 estrellas» y «Ver más» funcionan.

### INT-14 · Publicar solicitud
- [ ] General y dirigida: el botón Publicar se ve completo a 320 px.
- [ ] Dirigida sin profesional: el botón muestra «Elige un profesional para publicar» y el error se ve junto al selector.
- [ ] Interruptor de urgencia apagado: texto y apariencia de estado apagado.
- [ ] Franjas, presupuestos y fecha personalizada sin desbordes.
- [ ] Teclado: radios de destino, selector, franjas y Publicar con foco visible y orden lógico.

### INT-15 · Resumen de la solicitud
- [ ] Solicitud general y solicitud dirigida: textos específicos de cada una.
- [ ] 320/390 px: el aviso se apila y no tapa contenido.
- [ ] Modificar vuelve a INT-14 con los datos, sin duplicar la solicitud.
- [ ] Teclado y lector de pantalla: estados y botones con nombre accesible.
