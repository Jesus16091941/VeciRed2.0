"""Prueba en navegador (Playwright) del comportamiento de INT-08, INT-13, INT-14 e INT-15.

Uso, desde la raíz del repositorio:
    python3 pruebas/prueba_navegador.py

- Sirve public/ en un puerto libre de 127.0.0.1 (dominio local → vecired.js elige staging).
- Simula las respuestas del backend de staging. Cualquier llamada a producción se bloquea
  y hace fallar la prueba. No se contacta ningún backend real ni ninguna base de datos.
- Prueba comportamiento, no apariencia: las hojas de estilo y scripts de CDN (Tailwind,
  fuentes, Leaflet) se bloquean. Para la apariencia, ver pruebas/prueba_visual.py.
- Navegador: el Chromium de Playwright; si no está instalado, Chrome del sistema.
  Se puede forzar con la variable de entorno VECIRED_CHROME=/ruta/al/navegador.
"""
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

from playwright.sync_api import sync_playwright

PUBLIC = Path(__file__).resolve().parent.parent / "public"
STAGING = "https://vecired20-staging-int08.up.railway.app"
PRODUCCION = "vecired20-production"
ERROR_CDN = "tailwind is not defined"   # el CDN de Tailwind no carga sin red; no es un error del código

resultados = []


def ok(cond, texto):
    resultados.append((bool(cond), texto))
    print(("OK   " if cond else "FALLO") + "  " + texto)


def puerto_libre():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def lanzar_navegador(p):
    ruta = os.environ.get("VECIRED_CHROME")
    if ruta:
        return p.chromium.launch(executable_path=ruta, args=["--no-sandbox"])
    try:
        return p.chromium.launch(args=["--no-sandbox"])
    except Exception:
        for candidato in ("google-chrome", "chromium", "chromium-browser"):
            encontrado = shutil.which(candidato)
            if encontrado:
                return p.chromium.launch(executable_path=encontrado, args=["--no-sandbox"])
        raise SystemExit("No hay navegador: instala uno con 'python3 -m playwright install chromium' "
                         "o indica VECIRED_CHROME=/ruta/al/navegador")


PERFIL_PRIVADO = {
    "nombre_legal": "Pro Prueba", "nombre_publico": "Pro", "especialidad": "Gasfitería",
    "descripcion": "", "tarifa_visita": None, "tarifa_urgencia": None, "radio_cobertura_km": 5,
    "etiquetas": ["Calefont"], "certificaciones": [], "privacidad": {}, "notificaciones": {},
    "estado_verificacion": "pendiente", "barrio": "Centro",
}
PERFIL_PUBLICO = {
    "id": 77, "nombre_corto": "Pro P.", "nombre_publico": "Pro", "especialidad": "Gasfitería",
    "verificado": False, "etiquetas": [], "trabajos": [], "certificaciones": [], "comunas": [],
    "barrio": "Centro", "descripcion": "", "radio_cobertura_km": 5,
}
SESION = {"user": {"id": "77", "nombre": "Pro Prueba", "rol": "tech", "perfil": "certificado"},
          "token": "TOKEN77"}


class Entorno:
    def __init__(self, browser, base, permitir_cdn=False):
        self.browser = browser
        self.base = base
        # prueba_visual.py lo activa: necesita Tailwind, fuentes e iconos reales del CDN.
        self.permitir_cdn = permitir_cdn

    def abrir(self, ruta, sesion=None, ancho=390, alto=844):
        estado = {"produccion": [], "api": [], "errores": []}
        context = self.browser.new_context(viewport={"width": ancho, "height": alto})
        if sesion:
            context.add_init_script(
                "sessionStorage.setItem('vecired:user', %s);sessionStorage.setItem('vecired:token', %s);"
                "sessionStorage.setItem('vecired:role', %s);"
                % (json.dumps(json.dumps(sesion["user"])), json.dumps(json.dumps(sesion["token"])),
                   json.dumps(json.dumps("tech"))))
        base = self.base

        def ruta_red(route):
            url = route.request.url
            if url.startswith(base):
                return route.continue_()
            if PRODUCCION in url:
                estado["produccion"].append(url)
                return route.abort()
            if url.startswith(STAGING):
                req = route.request
                estado["api"].append((req.method, url.replace(STAGING, ""),
                                      req.headers.get("authorization"), req.post_data))
                if req.method == "OPTIONS":
                    return route.fulfill(status=204)
                cuerpo = {}
                if url.endswith("/profesionales/me/perfil") and req.method == "GET":
                    cuerpo = PERFIL_PRIVADO
                elif url.endswith("/profesionales/me/perfil") and req.method == "PUT":
                    cuerpo = {**PERFIL_PRIVADO, **json.loads(req.post_data or "{}")}
                elif url.endswith("/profesionales/77/perfil-publico"):
                    cuerpo = PERFIL_PUBLICO
                elif url.endswith("/logout"):
                    return route.fulfill(status=204, headers={"Access-Control-Allow-Origin": "*"})
                return route.fulfill(status=200, content_type="application/json", body=json.dumps(cuerpo),
                                     headers={"Access-Control-Allow-Origin": "*"})
            if self.permitir_cdn:
                return route.continue_()
            return route.abort()   # CDN y demás: sin red

        context.route("**/*", ruta_red)
        page = context.new_page()
        page.on("pageerror", lambda e: None if ERROR_CDN in str(e) else estado["errores"].append(str(e)))
        page.on("dialog", lambda d: d.dismiss())
        page.goto(base + ruta, wait_until="load")
        page.wait_for_timeout(600)
        return context, page, estado


def chips(page):
    return page.eval_on_selector_all(
        "#tags-container > *", "els => els.map(e => (e.firstElementChild || e).textContent.trim())")


def probar_int08(env):
    ctx, page, est = env.abrir("/INT-08.html", SESION, ancho=320)
    page.wait_for_function("document.querySelector('#tags-container') && "
                           "document.querySelector('#tags-container').textContent.includes('Calefont')",
                           timeout=5000)
    ok(page.title() == "INT-08 Perfil del técnico | VeciRed", "INT-08: <title> de v0.app")
    ok(page.locator("#tag-add").count() == 0, "INT-08: no existe el botón duplicado #tag-add")
    ok(page.locator(".vr-action-bar").count() == 1, "INT-08: barra de acciones con clase vr-action-bar")
    ok("min-w-0" in (page.get_attribute("#tag-input", "class") or "")
       and "shrink-0" in (page.get_attribute("#tag-agregar", "class") or ""),
       "INT-08: clases anti-desbordamiento en campo y botón")
    ok(page.eval_on_selector("#tag-input", "e => e.labels.length === 1 && "
                             "e.labels[0].textContent.trim() === 'Nueva especialidad'"),
       "INT-08: el campo tiene su etiqueta accesible «Nueva especialidad»")
    ok(any(m == "GET" and u == "/profesionales/me/perfil" and a == "Bearer TOKEN77"
           for m, u, a, _ in est["api"]), "INT-08: carga el perfil desde staging con el token")
    ok(chips(page) == ["Calefont"], "INT-08: muestra la especialidad guardada una sola vez")

    # Contador (int-08.js): formato, umbral de aviso y límite
    page.fill("#bio-input", "a" * 120)
    ok(page.text_content("#char-counter").strip() == "120 / 600 caracteres", "INT-08: contador al escribir (120)")
    ok("text-error" not in (page.get_attribute("#char-counter", "class") or ""), "INT-08: contador sin aviso bajo 550")
    page.fill("#bio-input", "b" * 560)
    ok(page.text_content("#char-counter").strip() == "560 / 600 caracteres"
       and "text-error" in (page.get_attribute("#char-counter", "class") or ""),
       "INT-08: contador marca aviso sobre 550 (560)")
    page.fill("#bio-input", "Descripción de prueba")
    ok(page.text_content("#char-counter").strip() == "21 / 600 caracteres", "INT-08: contador al acortar (21)")

    # Etiquetas (int-08.js)
    page.fill("#tag-input", "Termos")
    page.click("#tag-agregar")
    page.fill("#tag-input", "Duchas")
    page.press("#tag-input", "Enter")
    page.fill("#tag-input", "termos")
    page.click("#tag-agregar")
    ok(chips(page) == ["Calefont", "Termos", "Duchas"],
       "INT-08: agrega con botón y con Enter, sin duplicados (%s)" % chips(page))
    page.locator("#tags-container > *").first.locator("button").click()
    ok(chips(page) == ["Termos", "Duchas"], "INT-08: elimina una especialidad (%s)" % chips(page))

    # Vista previa (modal de int-08.js) con los datos actuales
    page.locator('[data-int08-accion="vista-previa"]').first.click()
    modal = page.locator("#modalVistaPrevia")
    ok(modal.is_visible() and "Termos, Duchas" in (modal.text_content() or ""),
       "INT-08: la vista previa abre y muestra las especialidades actuales")
    page.locator("#modalVistaPrevia [data-vista-cerrar]").first.click()
    ok(not modal.is_visible(), "INT-08: la vista previa se cierra")

    # Guardado
    page.locator('[data-int08-accion="guardar"]').first.click()
    page.wait_for_timeout(600)
    puts = [(a, b) for m, u, a, b in est["api"] if m == "PUT"]
    ok(len(puts) == 1, "INT-08: guardar envía exactamente 1 PUT")
    if puts:
        cuerpo = json.loads(puts[0][1])
        ok(puts[0][0] == "Bearer TOKEN77", "INT-08: el PUT lleva el token")
        ok(cuerpo.get("etiquetas") == ["Termos", "Duchas"], "INT-08: el PUT guarda las especialidades actuales")
        ok(cuerpo.get("descripcion") == "Descripción de prueba", "INT-08: el PUT guarda la descripción")

    # Cierre de sesión desde vecired.js: revoca el token en staging
    page.evaluate("window.VeciRed.users.logout()")
    page.wait_for_timeout(300)
    logouts = [a for m, u, a, _ in est["api"] if m == "POST" and u == "/logout"]
    ok(logouts == ["Bearer TOKEN77"], "vecired.js: logout llama a staging /logout con el token")
    ok(page.evaluate("sessionStorage.getItem('vecired:token')") is None, "vecired.js: logout borra el token")

    ok(not est["produccion"], "INT-08: ninguna llamada a producción")
    ok(not est["errores"], "INT-08: sin errores de JavaScript %s" % est["errores"][:2])
    ctx.close()


def probar_int13(env):
    ctx, page, est = env.abrir("/INT-13.html?profile=77")
    page.wait_for_function("document.title.indexOf('Pro P.') === 0", timeout=5000)
    page.wait_for_timeout(300)
    avisos = lambda: page.eval_on_selector_all(
        "p[role=status]", "els => els.filter(e => !e.hidden && /Aún no hay opiniones/.test(e.textContent)).length")
    ok(avisos() == 0, "INT-13 real: sin el aviso extra de v0.app al cargar")
    pestanas = page.locator("[data-review-tabs] > button")
    for i in range(pestanas.count()):
        pestanas.nth(i).click()
    ok(avisos() == 0, "INT-13 real: sin avisos duplicados al pulsar las %d pestañas" % pestanas.count())
    ok(pestanas.count() > 0 and pestanas.first.text_content().strip() == "Todas (0)",
       "INT-13 real: la pestaña dice «Todas (0)» (int-13.js)")
    ok(page.locator("button:has-text('opiniones restantes'), button:has-text('opiniones más')").count() == 0,
       "INT-13 real: sin botón «Ver más» de ejemplo")

    # Tooltip: el return de perfiles reales está después; debe seguir funcionando entero
    boton = page.locator('button[aria-label="Más información sobre el sello"]')
    tip = page.locator("#vr-seal-tip")
    ok(boton.count() == 1, "INT-13 real: tooltip del sello presente")
    if boton.count():
        boton.click()
        ok(tip.is_visible() and boton.get_attribute("aria-expanded") == "true",
           "INT-13 real: clic abre el tooltip (aria-expanded=true)")
        page.keyboard.press("Escape")
        ok(not tip.is_visible() and boton.get_attribute("aria-expanded") == "false",
           "INT-13 real: Escape cierra el tooltip")
        boton.focus()
        page.keyboard.press("Enter")
        ok(tip.is_visible(), "INT-13 real: se abre con teclado (Enter)")
        page.locator("h1").first.click()
        ok(not tip.is_visible(), "INT-13 real: clic fuera cierra el tooltip")
        ok(len((tip.text_content() or "").strip()) > 0, "INT-13 real: el tooltip tiene texto")
    ok(any(u == "/profesionales/77/perfil-publico" for _, u, _, _ in est["api"]),
       "INT-13 real: pide el perfil a staging")
    ok(not est["produccion"], "INT-13 real: ninguna llamada a producción")
    ok(not est["errores"], "INT-13 real: sin errores de JavaScript %s" % est["errores"][:2])
    ctx.close()

    ctx, page, est = env.abrir("/INT-13.html")
    lista = ".space-y-space-lg.mt-space-md > article"
    visibles = lambda: page.eval_on_selector_all(lista, "els => els.filter(e => !e.hidden && e.offsetParent !== null).length")
    pestanas = page.locator("[data-review-tabs] > button")
    todas = page.eval_on_selector_all(lista, "els => els.length")
    ok(pestanas.count() == 3 and todas > 0, "INT-13 demo: pestañas y %d opiniones de ejemplo" % todas)
    if pestanas.count() == 3:
        pestanas.nth(2).click()
        cinco = visibles()
        ok(pestanas.nth(2).get_attribute("aria-pressed") == "true" and cinco <= todas,
           "INT-13 demo: filtro «5 estrellas» activo (%d de %d)" % (cinco, todas))
        pestanas.nth(0).click()
        ok(visibles() == min(3, todas), "INT-13 demo: «Todas» muestra las 3 primeras (%d)" % visibles())
    ok(page.locator('button[aria-label="Más información sobre el sello"]').count() == 1,
       "INT-13 demo: tooltip del sello presente")
    ok(not est["errores"], "INT-13 demo: sin errores de JavaScript %s" % est["errores"][:2])
    ctx.close()


def probar_int14(env):
    # Una sola llamada final a updateDestinationUI() tras refreshCategory()
    fuente = (PUBLIC / "INT-14.html").read_text(encoding="utf-8")
    llamadas = len(re.findall(r"updateDestinationUI\(\);", fuente))
    # Bloque final del script de inicio: desde la ÚLTIMA llamada a refreshCategory() hasta su </script>
    inicio_final = fuente.rfind("refreshCategory();")
    bloque_final = fuente[inicio_final:fuente.find("</script>", inicio_final)] if inicio_final != -1 else ""
    ok(llamadas == 3, "INT-14: 3 llamadas a updateDestinationUI() en total (radio, selector, final): %d" % llamadas)
    ok(bloque_final.count("updateDestinationUI();") == 1,
       "INT-14: exactamente 1 llamada final, sin duplicado (%d)" % bloque_final.count("updateDestinationUI();"))

    ctx, page, est = env.abrir("/INT-14.html?profile=seed-t-lucia")
    ok(page.locator('input[name="vr-request-destination"][value="specific"]').is_checked(),
       "INT-14: ?profile= marca «solicitud dirigida»")
    ok("Lucía Muñoz" in (page.text_content("#vr-request-destination-status") or ""),
       "INT-14: el estado nombra a la profesional de la URL")
    ok(page.eval_on_selector("#vr-specific-professional-wrap", "e => !e.classList.contains('hidden')"),
       "INT-14: el selector de profesional está visible")
    ok(not est["errores"], "INT-14 dirigida: sin errores de JavaScript %s" % est["errores"][:2])
    ctx.close()

    ctx, page, est = env.abrir("/INT-14.html?destino=general")
    ok(page.locator('input[name="vr-request-destination"][value="general"]').is_checked(),
       "INT-14: ?destino=general marca «solicitud general»")
    ok(not est["errores"], "INT-14 general: sin errores de JavaScript %s" % est["errores"][:2])
    ctx.close()

    # Publicación dirigida sin profesional: debe bloquearse (clic y teclado)
    ctx, page, est = env.abrir("/INT-14.html")
    page.check('input[name="vr-request-destination"][value="specific"]')
    page.select_option("#vr-specific-professional", "")
    # INT-14 reescribe el data-go del botón con parámetros (INT-15.html?destino=...): se busca por prefijo.
    publicar = page.locator('[data-go^="INT-15.html"]').filter(has_text=re.compile("Elige un profesional|Publicar"))
    ok(publicar.count() == 1, "INT-14: hay exactamente 1 botón de publicar (%d)" % publicar.count())
    boton = publicar.first
    antes = page.evaluate("localStorage.getItem('vecired:agenda:requests:v1')")
    ok(boton.get_attribute("aria-disabled") == "true"
       and "Elige un profesional para publicar" in (boton.text_content() or ""),
       "INT-14: sin profesional, el botón queda deshabilitado y lo indica")
    # aria-disabled no impide el clic de un usuario real; Playwright sí lo espera, así que se fuerza
    # para comprobar que es INT-14 quien bloquea la publicación.
    boton.click(force=True)
    page.wait_for_timeout(400)
    ok(page.url.split("?")[0].endswith("/INT-14.html"), "INT-14: el clic no navega a INT-15")
    ok(page.eval_on_selector("#vr-specific-professional-error", "e => !e.classList.contains('hidden')")
       and page.get_attribute("#vr-specific-professional", "aria-invalid") == "true",
       "INT-14: muestra el error y marca el selector como inválido")
    ok(page.evaluate("document.activeElement && document.activeElement.id") == "vr-specific-professional",
       "INT-14: el foco va al selector de profesional")
    boton.focus()
    page.keyboard.press("Enter")
    page.wait_for_timeout(400)
    ok(page.url.split("?")[0].endswith("/INT-14.html"), "INT-14: Enter tampoco publica")
    ok(page.evaluate("localStorage.getItem('vecired:agenda:requests:v1')") == antes,
       "INT-14: no se guarda ninguna solicitud")
    page.select_option("#vr-specific-professional", "seed-t-lucia")
    ok(boton.get_attribute("aria-disabled") == "false" and "Lucía" in (boton.text_content() or "")
       and page.eval_on_selector("#vr-specific-professional-error", "e => e.classList.contains('hidden')"),
       "INT-14: al elegir profesional se habilita y se quita el error")
    # Caso contrario: con profesional elegido, publicar sí avanza y guarda (la prueba distingue ambos casos)
    page.fill("#serviceDescription", "Se cortó la luz de la cocina y salta el automático.")
    boton.click(force=True)
    page.wait_for_timeout(1200)
    guardadas = json.loads(page.evaluate("localStorage.getItem('vecired:agenda:requests:v1')") or "[]")
    ok("/INT-15.html" in page.url and "profile=seed-t-lucia" in page.url,
       "INT-14: con profesional elegido, publicar navega a INT-15 dirigida")
    ok(len(guardadas) == 1 and guardadas[0].get("destino") == "specific"
       and guardadas[0].get("profileId") == "seed-t-lucia",
       "INT-14: con profesional elegido se guarda 1 solicitud dirigida")
    ok(not est["errores"], "INT-14 bloqueo: sin errores de JavaScript %s" % est["errores"][:2])
    ok(not est["produccion"], "INT-14: ninguna llamada a producción")
    ctx.close()


def probar_int15(env):
    ctx, page, est = env.abrir("/INT-15.html")
    ok(not est["errores"], "INT-15: carga sin errores de JavaScript %s" % est["errores"][:2])
    ok(not est["produccion"], "INT-15: ninguna llamada a producción")
    ctx.close()


def main():
    if not (PUBLIC / "vecired.js").is_file():
        raise SystemExit("No encuentro public/vecired.js en %s" % PUBLIC)
    puerto = puerto_libre()
    servidor = subprocess.Popen([sys.executable, "-m", "http.server", str(puerto), "--bind", "127.0.0.1"],
                                cwd=PUBLIC, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1)
    try:
        with sync_playwright() as p:
            browser = lanzar_navegador(p)
            env = Entorno(browser, "http://127.0.0.1:%d" % puerto)
            for prueba in (probar_int08, probar_int13, probar_int14, probar_int15):
                try:
                    prueba(env)
                except Exception as error:   # una pantalla que falla no oculta las demás
                    ok(False, "%s se interrumpió: %s" % (prueba.__name__, str(error).splitlines()[0]))
            browser.close()
    finally:
        servidor.terminate()

    fallos = [t for c, t in resultados if not c]
    print("\n%d comprobaciones, %d fallos" % (len(resultados), len(fallos)))
    sys.exit(1 if fallos else 0)


if __name__ == "__main__":
    main()
