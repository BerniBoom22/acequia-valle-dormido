# Acequia: el valle dormido

Aventura gráfica **point-and-click cozy** para Android (Godot 4.8, GDScript, portrait 720×1280). Eres la nueva guarda de una acequia centenaria en un valle mediterráneo ficticio: restaura el riego tramo a tramo, sin temporizadores ni muerte, 100% offline.

**Estado: vertical slice v0.1.0** — Capítulo 1 completo («La compuerta atascada»), jugable de principio a fin.

## Cómo jugar
Toca los puntos brillantes del escenario para explorar. Recoge objetos, selecciónalos en la mochila y toca dónde usarlos (o toca directamente el lugar: la guarda usa lo que lleva si encaja). El diario 📓 muestra el objetivo; la pista 💡 es opcional (anuncio voluntario simulado o 5 gotas). Resolver puzles da gotas 💧 para cosméticos (pañuelos) y pistas.

Solución del capítulo 1 (spoiler): examina la compuerta → gancho en la caseta → retira la rama → aceitera bajo la higuera → aceita la rueda → rama como palanca en las piedras → manivela → colócala en la rueda → gira la rueda.

## Probar
- Web: sirve `build/web/` con cualquier servidor estático (`python3 -m http.server -d build/web`) y abre la página. En el móvil, misma red y la IP del PC.
- Editor: abre el proyecto con Godot 4.8 y pulsa Play. Escena principal: `scenes/main.tscn` (un solo Control raíz; las pantallas se montan por código desde `scripts/ui/app.gd`).
- Smoke test: `godot --headless --path . -- --smoke` completa el capítulo por la vía lógica y verifica la recuperación de guardado corrupto (`SMOKE_OK`).
- Capturas: `godot --path . --resolution 720x1280 -- --shot=menu|scene|dialogue|final`.

## Arquitectura
```
scripts/core/      EventBus (señales tipadas) · GameState (única fuente de verdad)
                   SaveSystem (JSON versionado, atómico, backup) · SceneRouter
scripts/gameplay/  PuzzleEngine (lógica pura, testeable) · ChapterData (carga data/*.json)
scripts/ui/        App (pantallas) · SceneView (escenario parallax + hotspots) · UiFactory (estilos)
scripts/audio/     AudioDirector (música procedural con crossfade, SFX con pool+cooldown)
scripts/platform/  AdsService / BillingService / HapticsService tras interfaz (simulados)
data/              chapter1.json: objetivos, pistas, ítems y diálogos ES (+objetivos EN)
```
La UI nunca decide lógica: toca un hotspot → `PuzzleEngine.interact()` devuelve resultado → la UI muestra diálogo, gotas y efectos. Guardado en `user://save.json` (+`.bak`), versión 1 con migración. Debug overlay solo en builds de depuración.

## Placeholder vs asset real
| Parte | Ahora | Antes de publicar |
|---|---|---|
| Fondos/personaje | Vectorial procedural por código | Ilustración final o asumir el estilo vectorial puliéndolo |
| Música/SFX | Síntesis procedural | Composición/licencia y mezcla final |
| Fuente | Por defecto de Godot | Fuente con licencia clara y personalidad |
| Anuncios/compras | Simulados tras interfaz | AdMob + Play Billing reales (TODOs en `scripts/platform/`) |
| Icono/capturas | Generados (`assets/store/`) | Revisar y añadir gráfico destacado 1024×500 |

## Fase 3 · Checklist Android (resumen)
1. Instalar JDK 17 + Android SDK y plantillas Android de Godot 4.8; preset AAB ya listo en `export_presets.cfg` (package `es.acequia.valledormido`, v0.1.0). Sin JDK/SDK en esta máquina no se ha exportado Android.
2. Generar keystore de subida y guardarlo con copia de seguridad (si se pierde, no se puede actualizar la app).
3. Cuenta de desarrollador Google Play (25 USD una vez) + verificación de identidad.
4. Exportar AAB firmado, pista interna en tu móvil, y prueba cerrada: 12 testers / 14 días (cuentas personales nuevas).
5. Ficha: título, descripciones ES/EN, icono 512, capturas, gráfico destacado, clasificación de contenido, Data Safety (sin recogida de datos hasta conectar AdMob) y política de privacidad en URL pública.
6. AdMob: cuenta, bloque recompensado, IDs de prueba oficiales en desarrollo, UMP/GDPR, IDs reales solo en release. Play Billing para capítulos extra/cosméticos.
7. QA en dispositivos reales: Safe Area (notch), 16:9–20:9, tablet, batería/térmicas, 60 FPS y modo calidad Baja.

Expectativas honestas: un cozy de nicho sin marketing ingresa poco al principio; el valor está en capítulos acumulables, reseñas y comunidad. Sin anuncios forzados: solo recompensado voluntario y contenido extra de pago.
