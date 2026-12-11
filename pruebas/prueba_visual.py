"""Pruebas visuales de INT-08, INT-13, INT-14 e INT-15 a 320, 390 y 1440 px de ancho.

Uso, desde la raíz del repositorio y CON acceso a internet (Tailwind, fuentes e iconos
se cargan desde CDN):
    python3 pruebas/prueba_visual.py

- Guarda capturas de página completa en pruebas/capturas/ para revisarlas a mano.
- Comprueba automáticamente: sin desplazamiento horizontal, botones clave dentro de la
  pantalla y sin texto cortado, y que el navegador flotante no tape la barra de acciones.
- Si Tailwind NO carga, las pruebas NO son válidas: el script lo dice y termina con
  código 2. Nunca las da por aprobadas sin estilos.
- Backend simulado como en prueba_navegador.py: no contacta staging, producción ni
  ninguna base de datos.

Las comprobaciones automáticas no sustituyen la revisión de las capturas.

Diagnóstico del propio script (sin internet): VECIRED_VISUAL_DIAGNOSTICO=1 ejecuta las
comprobaciones aunque Tailwind no cargue, solo para verificar que el script funciona.
En ese modo el resultado SIEMPRE es "no válido" (código 2) y no se guardan capturas.
"""
import os
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prueba_navegador as base   # noqa: E402  (reutiliza servidor, navegador y backend simulado)
from playwright.sync_api import sync_playwright   # noqa: E402

CAPTURAS = Path(__file__).resolve().parent / "capturas"
DIAGNOSTICO = os.environ.get("VECIRED_VISUAL_DIAGNOSTICO") == "1"
ANCHOS = [(320, 640), (390, 844), (1440, 900)]
PANTALLAS = [
    ("INT-08", "/INT-08.html", True),
    ("INT-13-real", "/INT-13.html?profile=77", False),
    ("INT-13-demo", "/INT-13.html", False),
    ("INT-14-general", "/INT-14.html?destino=general", False),
    ("INT-14-dirigida", "/INT-14.html?profile=seed-t-lucia", False),
    ("INT-15", "/INT-15.html", False),
]

# Elementos que no deben salirse de la pantalla ni cortar su texto
CLAVE = {
    "INT-08": ["#tag-input", "#tag-agregar", ".vr-action-bar button"],
    "INT-13-real": ["[data-review-tabs] > button", 'button[aria-label="Más información sobre el sello"]'],
    "INT-13-demo": ["[data-review-tabs] > button"],
    "INT-14-general": ['[data-go^="INT-15.html"]', 'input[name="vr-request-destination"]'],
    "INT-14-dirigida": ['[data-go^="INT-15.html"]', "#vr-specific-professional"],
    "INT-15": ["main a, main button"],
}

JS_TAILWIND = """() => {
  // Tailwind activo: el script del CDN define window.tailwind y una utilidad conocida produce estilo.
  const p = document.createElement('div');
  p.className = 'hidden';
  document.body.appendChild(p);
  const oculto = getComputedStyle(p).display === 'none';
  p.remove();
  return typeof window.tailwind !== 'undefined' && oculto;
}"""

JS_DESBORDE = """() => ({
  ancho: window.innerWidth,
  scroll: Math.max(document.documentElement.scrollWidth, document.body.scrollWidth)
})"""

JS_FUERA = """(sel) => Array.from(document.querySelectorAll(sel))
  .filter(e => e.offsetParent !== null || getComputedStyle(e).position === 'fixed')
  .map(e => {
    const r = e.getBoundingClientRect();
    const fuera = r.left < -1 || r.right > window.innerWidth + 1;
    const cortado = e.scrollWidth > e.clientWidth + 1 && getComputedStyle(e).overflow !== 'visible';
    return (fuera || cortado) ? ((e.id ? '#' + e.id : e.tagName) + ' "' + (e.textContent || e.value || '').trim().slice(0, 30) + '"'
      + (fuera ? ' fuera de pantalla' : '') + (cortado ? ' texto cortado' : '')) : null;
  }).filter(Boolean)"""

JS_SOLAPE = """() => {
  const nav = document.querySelector('.vr-screen-nav');
  const barra = document.querySelector('.vr-action-bar');
  if (!nav || !barra) return null;
  const a = nav.getBoundingClientRect(), b = barra.getBoundingClientRect();
  if (getComputedStyle(nav).opacity === '0') return false;
  return !(a.bottom <= b.top || a.top >= b.bottom || a.right <= b.left || a.left >= b.right);
}"""


def main():
    CAPTURAS.mkdir(exist_ok=True)
    puerto = base.puerto_libre()
    servidor = subprocess.Popen([sys.executable, "-m", "http.server", str(puerto), "--bind", "127.0.0.1"],
                                cwd=base.PUBLIC, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1)
    sin_estilos = []
    try:
        with sync_playwright() as p:
            browser = base.lanzar_navegador(p)
            env = base.Entorno(browser, "http://127.0.0.1:%d" % puerto, permitir_cdn=True)
            for nombre, ruta, con_sesion in PANTALLAS:
                for ancho, alto in ANCHOS:
                    etiqueta = "%s @ %dpx" % (nombre, ancho)
                    ctx, page, est = env.abrir(ruta, base.SESION if con_sesion else None, ancho=ancho, alto=alto)
                    try:
                        page.wait_for_load_state("networkidle", timeout=15000)
                    except Exception:
                        pass
                    page.wait_for_timeout(800)
                    if not page.evaluate(JS_TAILWIND):
                        sin_estilos.append(etiqueta)
                        print("NO VÁLIDA  %s: Tailwind no cargó (¿sin internet?)" % etiqueta)
                        if not DIAGNOSTICO:
                            ctx.close()
                            continue
                    archivo = CAPTURAS / ("%s-%d.png" % (nombre, ancho))
                    if not DIAGNOSTICO:
                        page.screenshot(path=str(archivo), full_page=True)
                    d = page.evaluate(JS_DESBORDE)
                    base.ok(d["scroll"] <= d["ancho"] + 1,
                            "%s: sin desplazamiento horizontal (contenido %d px, ventana %d px)"
                            % (etiqueta, d["scroll"], d["ancho"]))
                    for sel in CLAVE.get(nombre, []):
                        problemas = page.evaluate(JS_FUERA, sel)
                        base.ok(not problemas, "%s: %s dentro de pantalla y sin cortes %s"
                                % (etiqueta, sel, problemas[:3] if problemas else ""))
                    if nombre == "INT-08":
                        solape = page.evaluate(JS_SOLAPE)
                        base.ok(solape is not True, "%s: el navegador flotante no tapa la barra de acciones" % etiqueta)
                    base.ok(not est["produccion"], "%s: ninguna llamada a producción" % etiqueta)
                    base.ok(not est["errores"], "%s: sin errores de JavaScript %s" % (etiqueta, est["errores"][:2]))
                    if not DIAGNOSTICO:
                        print("        captura: %s" % archivo)
                    ctx.close()
            browser.close()
    finally:
        servidor.terminate()

    total = len(PANTALLAS) * len(ANCHOS)
    if DIAGNOSTICO:
        fallos = [t for c, t in base.resultados if not c]
        print("\nDIAGNÓSTICO: el script ejecutó %d comprobaciones (%d fallos) SIN estilos reales. "
              "Esto NO es una prueba visual válida." % (len(base.resultados), len(fallos)))
        sys.exit(2)
    if sin_estilos:
        print("\nPRUEBAS VISUALES NO VÁLIDAS: %d de %d combinaciones sin Tailwind. "
              "Ejecútalas en un equipo con acceso a internet." % (len(sin_estilos), total))
        sys.exit(2)
    fallos = [t for c, t in base.resultados if not c]
    print("\n%d comprobaciones automáticas, %d fallos. Revisa además las capturas en %s"
          % (len(base.resultados), len(fallos), CAPTURAS))
    sys.exit(1 if fallos else 0)


if __name__ == "__main__":
    main()
