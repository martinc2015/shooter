# Cazador

Estas instrucciones se aplican a todo el repositorio.

## Motor, jugabilidad y personajes

- Usá Godot 4 y mantené la perspectiva en primera persona.
- Conservá la portada de Cazador con Jugar y Configuración, y mantené sincronizadas las funciones y versiones de Windows y web.
- Mantené los modelos semirrealistas derivados de MakeHuman y sus animaciones esqueléticas.
- Conservá como base los 900 peatones y los 40 perfiles actuales.
- Preservá la variedad visual y la correspondencia de atributos, texturas y geometría de los personajes.
- Usá únicamente recursos con licencias compatibles con el proyecto y su distribución en ambas plataformas.

## Calidad gráfica y rendimiento

- Priorizá la mejora gráfica continua.
- Usá perfiles gráficos independientes para Windows y navegador. Las restricciones de la web no deben limitar la calidad gráfica de Windows.
- Apuntá a 120 FPS a 1920 × 1080 en hardware compatible.
- Optimizá los tiempos de carga y el uso de CPU, GPU y memoria.

## Pruebas y comunicación

- Ejecutá las pruebas en segundo plano, sin sonido, sin quitar el foco ni interferir con el escritorio.
- Abrí el juego en una ventana visible únicamente cuando el usuario lo solicite. Usá una ventana pequeña en la esquina superior izquierda.
- Durante tareas prolongadas, mostrá una barra de progreso y actualizala periódicamente.
- Nunca inventes resultados de pruebas. Informá qué verificaste, en qué condiciones y qué quedó sin comprobar.

## Versionado y publicación

- Conservá el mecanismo de versionado del proyecto y los datos de fecha y autor del commit en ambas versiones.
- Validá las mejoras en Windows y en el navegador antes de publicar ambas versiones sincronizadas.
- Trabajá siempre sobre `main`.
- Al terminar cada tarea con cambios, hacé commit y `git push origin main` sin `[skip ci]` ni confirmación adicional, salvo que el usuario indique lo contrario. Terminá con el push. Solo consultá Actions o verificá Pages si el usuario lo pide.
- No crees ramas alternativas ni ramas de respaldo.
- No subas cambios que no funcionen. Ejecutá las pruebas correspondientes antes del push.
- No pierdas cambios existentes. Preservá los cambios ajenos a la tarea al integrar, guardar o limpiar Git.
- Nunca uses `git push --force`, `--force-with-lease` ni otras formas de push forzado.

## Identidad y método

Cazador es un shooter 3D en primera persona ambientado en Buenos Aires. Es independiente de Cazando Pancitas. Trabajá exclusivamente en este proyecto, sin tocar otros repositorios ni hacer cambios ajenos al pedido. Buscá la máxima calidad visual realista. Evitá efectos caricaturescos.

- Al iniciar cada sesión leé este archivo y luego `PENDIENTES_MEJORAS.md` si existe. Respondé en español rioplatense, directo y conciso.
- Conservá mecánicas y avances anteriores. Mantené ametralladora y bazooka, rueda del mouse y teclas 1 y 2, daño radial con cobertura, ragdoll articulado y reactivación de cadáveres sin puntos duplicados. Conservá sangre abundante y realista y priorizá sonidos naturales ligados a la física. No cambies portada, menú ni controles salvo pedido expreso.
- El hardware objetivo depende de cada usuario. La AMD Radeon RX 6600 a 1920 × 1080 en Alto con meta de 120 FPS es la referencia personal. Mantené Bajo, Medio, Alto y Ultra, MultiMesh, LOD, reutilización de objetos y shaders optimizados para los 900 peatones. Nunca bajes la calidad en silencio ni extrapoles FPS sin medición.
- Resolvé problemas autónomamente, sin confirmaciones innecesarias. Usá pruebas focalizadas para evitar regresiones. Reservá las extensas para pedidos explícitos o necesidades técnicas justificadas. No repitas auditorías ni trabajo terminado.
- Cuidá los tokens. Tras cada bloque registrá avances, errores, verificaciones, commit y próximos pasos exactos en el documento temporal `PENDIENTES_MEJORAS.md`. Si queda poco contexto priorizá guardar cambios y actualizarlo. Mantené las reglas permanentes y los cambios de arquitectura en este archivo.

## Mapa del proyecto

- `project.godot` inicia `start_menu.tscn`. `start_menu.gd` hereda de `direct_start.gd`, que carga `game_session.tscn`. `menu_session.gd` gestiona música y entrada a la partida. `city.tscn` y `city.gd` construyen el distrito, colisiones y nodos de juego. `shooter/district.gd` ajusta materiales, iluminación, sombras y partículas ambientales. Revisá sus ajustes finales además de `graphics.gd`, `desktop_quality.gd` y `mobile_quality.gd`. Windows usa Forward+ y Web usa GL Compatibility.
- `player.gd` controla cámara y movimiento. `crowd.gd` sigue las rutas de `pedestrian_paths.gd`, separa vecinos por celdas y agrupa personajes por perfil y tres LOD. `shooter/people/` contiene mallas y poses. `people.gdshader` interpola la marcha por vértice y aplica la textura de correcciones físicas. `pedestrian_sight.gd` calcula cápsulas de impacto a partir de las mismas poses. `hit_reactions.gd` define reacciones por zona.
- `arcade_action.gd` coordina selección, disparo, puntaje, audio, sangre y HUD. `arcade_blaster.gd` anima el arma de ráfaga. `arcade_launcher.gd` controla retroceso, recarga, misil reutilizable y trayectoria por segmentos. `shooter/blast.gd` resuelve impactos, cobertura y curvas independientes de daño e impulso a 5, 10, 16 y 30 m. `shooter/ragdoll.gd` vincula diez cuerpos y nueve articulaciones a la pose congelada, duerme al estabilizar y admite nuevos impulsos.
- `shooter/detonation.gd` administra emisores, escombros, luces y marcas. `core.gdshader`, `plume.gdshader` y `pressure.gdshader` en esa carpeta generan núcleo, humo y distorsión. Los materiales de sangre y sus emisores se inicializan desde `arcade_action.gd`. Las muestras están en `assets/audio/`.

## Comandos desde la raíz

Usá Godot 4.7.2 con las plantillas de la misma versión. En PowerShell reemplazá `godot` por el ejecutable instalado si no está en PATH. El inicio interactivo solicitado se hace con `.\JugarCazador.cmd` (acepta GODOT_EXE) o `godot --path .`. Godot importa y compila scripts al cargar. Para exportaciones locales usá directorios ignorados y evitá sobrescribir docs.

```powershell
godot --headless --audio-driver Dummy --path . --import
godot --headless --audio-driver Dummy --path . --script tests/blast.gd
New-Item -Type Directory -Force .godot/win,.godot/web
godot --headless --path . --export-release Windows .godot/win/JugarCazador.exe
godot --headless --path . --export-release Web .godot/web/index.html
python tests/web_dlc3_smoke.py .godot/web
```

Distribuí EXE y PCK juntos. La prueba web usa Playwright Chromium. Para medir con GPU usá `python tests/run_isolated_render.py RUTA_ABSOLUTA_AL_EXE --audio-driver Dummy --disable-vsync --path . -s tests/blast.gd` en el escritorio privado de Windows. Las capturas agregan pausas, medí por separado.

## Entrega

Repositorio `martinc2015/cazador`. Un commit guarda localmente. `git push origin main` actualiza el remoto y dispara `.github/workflows/version-deploy.yml`. El flujo también admite ejecución manual. `scripts/stamp_version.py` genera build_info.json con SHA, fecha, autor y versión según el historial, excluyendo del incremento los commits con `[skip ci]` o `[same version]`. Usá los mismos metadatos para ambas plataformas. Actions instala Godot, verifica, exporta Web, ejecuta `scripts/prepare_web.mjs` y publica el artefacto en Pages. Verificá build y deploy para el SHA correcto y la versión servida en https://martinc2015.github.io/cazador/ antes de confirmar publicación efectiva.

## Audio de contacto

`shooter/body_contact.gd` lee contactos del servidor físico y agrupa golpes por personaje. `shooter/detonation.gd` mezcla las voces espaciales. Usá el metadato `foley` del collider para precisar road, concrete, prop, wall o soil. `python tools/body_foley.py` regenera las muestras originales con NumPy. El juego carga WAV sin dependencias de Python.

## Sangre

`shooter/blood.gd` mantiene gotas con barrido por rayos, manchas orientadas, huellas de deslizamiento y charcos con crecimiento finito al recibir settled. `shooter/blood.gdshader` comparte ruido entre películas y niebla. `shooter/drops.gdshader` deforma gotas. `arcade_action.gd` conserva los emisores de partículas y la acumulación por personaje de la ametralladora. El contacto nuevo se registra por posición, no se mueve el charco previo. Ajustá LIMIT, STREAMS y LIFETIME en blood.gd según el presupuesto de la plataforma.

`python tools/launcher_audio.py` regenera la presión y la salida de gases sin impactos incrustados. Las caídas se reproducen únicamente por contactos. Usá `tests/launcher_audio.gd` con Godot y `node tests/web_launcher_audio.mjs RUTA_AL_INDEX.PCK` sobre la exportación local antes de dividir el paquete para Pages.

## Separación de segmentos por bazooka

- Solo la bazooka activa la separación. Conservá una única identidad, baja y puntuación por peatón. `arcade_launcher.gd` pasa la pieza alcanzada a `shooter/blast.gd`, que calcula cobertura e impulso por grupo. Una pieza alejada puede recibir un impacto sin despertar el torso.
- `shooter/ragdoll.gd` reutiliza los diez cuerpos del personaje. Desde 10,2 m/s de impulso efectivo puede liberar uniones según dirección y azar individual. Con impacto directo o desde 15,85 m/s libera todas las uniones disponibles. Mantené pose, velocidad y reposo por grupo. El presupuesto de detalle ajusta contactos entre extremidades lejanas según plataforma y calidad. Nunca limites las víctimas ni las colisiones con el escenario por LOD.
- `crowd.gd` envía cada personaje separado exclusivamente al MultiMesh de `shooter/segment_meshes.gd` por perfil y LOD. El volumen de visibilidad incluye todas las piezas. En `people.gdshader` los primeros 30 texeles guardan las diez transformaciones y el rojo del texel 30 guarda las roturas en bits 1 a 9. Sincronizá la jerarquía del shader con PARENT y el generador. Cada triángulo pertenece a un segmento y los cierres se muestran entre grupos separados.
- Si cambia la topología, el orden de perfiles o los pesos, regenerá `shooter/segment_seams.res` desde la raíz con `godot --headless --audio-driver Dummy --path . -s tools/build_segment_seams.gd`. Guardá el recurso generado junto al cambio. Validá las 120 variantes con `godot --headless --audio-driver Dummy --path . -s tests/segment_meshes.gd` y los reimpactos con `godot --headless --audio-driver Dummy --path . -s tests/blast.gd`.
- Conservá los efectos de sangre existentes y el audio agrupado por personaje de `shooter/body_contact.gd`. La liberación de uniones y el vuelo son silenciosos. El sonido de cada caída requiere contacto físico.

## Inicio y escalabilidad

- Mantené la portada interactiva y medí por separado primer dibujo y tiempo desde Jugar hasta el primer cuadro controlable. Usá `tests/startup.gd` en escritorio privado con audio Dummy, sin capturas. Indicá qué cachés estaban disponibles. No traslades trabajo al primer movimiento o disparo.
- En Windows `start_menu.gd` solicita la precarga de datos de `direct_start.gd` tras el primer dibujo. ResourceLoader solapa los atlas, la animación activa y 120 mallas con la construcción de la escena. Hasta 8 GiB se adelanta solo el atlas principal. Liberá los pedidos después de que la escena adquiera sus referencias. Mantené la creación de nodos en el hilo principal. Si cambia el árbol procedural, regenerá el recurso con `godot --headless --audio-driver Dummy -s tools/bake_grove.gd`.
- En Web `scripts/split_pck.mjs` separa los recursos del menú y el distrito. El HTML inicia la descarga diferida al mostrar el menú. La presencia de `shooter/people/humano_00_cerca.res` indica que el distrito está montado. Conservá las 120 mallas activas, sin incluir las del catálogo legado redundante. `crowd.gd` permite ceder cuadros durante la carga Web según el tiempo consumido. Probá el paquete dividido con `scripts/prepare_web.mjs` en una exportación temporal y `tests/web_dlc3_smoke.py`.
- `graphics.gd` obtiene las capacidades que expone la plataforma. No confundas hilos con núcleos físicos ni memoria asignada con VRAM disponible. La firma de hardware se guarda localmente en `user://graphics.cfg` por plataforma. Recalculá Auto al inicio, respetando siempre la selección manual, escala, VSync y máximo de cuadros. Escalas 3D del perfil, 70 %, 85 % y 100 % en `graphics_options.gd`.
- `city.gd` mide tiempo real de cuadros en Auto con el jugador activo. `desktop_quality.gd` y `mobile_quality.gd` usan dos ventanas lentas de tres segundos para bajar y cinco favorables para recuperar. PC espera al menos 55 s tras bajar antes de promover. Cambiá solo presupuestos de representación y simulación decorativa, nunca reglas, población ni daño. Verificá con `tests/graphics.gd`.

## Ventanas destructibles

- `shooter/district.gd` registra planos orientados del MultiMesh en `shooter/windows.gd` por celdas de 6 m. No instancies cuerpos para cada vidrio. El identificador usa dos bytes en los canales B y A de los datos de instancia. El atlas de estado se actualiza solo al cambiar y persiste por partida. Mantené sincronizados UV, marcos, perforaciones y máscaras de `shooter/glazing.gdshader`. El interior es una representación por paralaje con pared sólida detrás.
- `arcade_action.gd` y `shooter/blast.gd` comparan la intersección de vidrio con el primer obstáculo. `arcade_launcher.gd` propaga rotura hasta 10 m según orientación y cobertura, independiente de los radios de daño. Las capas 16 y 32 distinguen mobiliario para fragmentos y cobertura de balcones. Los edificios mantienen colisión escalonada por altura. Probá con `godot --headless --audio-driver Dummy --fixed-fps 60 -s tests/windows.gd`.
- `shooter/glass_fx.gd` comparte 60 geometrías Voronoi extruidas y cascos convexos. Reutiliza cuerpos y emisores GPU al romper, con límites de 18/40/76/124 en escritorio y 8/18/32/50 en Web. No borres daño al reciclar. Audio 3D limitado a ocho voces, dos tomas por evento. `python tools/glass_audio.py` regenera las catorce muestras originales con NumPy.

## Posturas de caída y contactos

- `shooter/ragdoll.gd` obtiene los centros articulares desde la paleta de marcha en la fase de caída. Conservá el orden de `PARENT` y `segment_of` independiente de las cápsulas de puntería. Hay diez cuerpos, cuatro bisagras en codos y rodillas y cinco conos en hombros, caderas y cuello. La muñeca conserva la orientación animada respecto del antebrazo. El calzado tiene un apoyo adicional solidario a la pierna.
- `shooter/landing.gd` calcula rotaciones para las caídas comunes sin crear cuerpos físicos. Se conservan la simulación de raíz y las zonas de daño. La pose local se transfiere al ragdoll si llega otro impulso. Ambas rutas comparten la textura de correcciones y conservan la escala individual. Sincronizá las alturas de calle, vereda y mercado en `people.gdshader` si cambia el piso.
- Al activar el ragdoll, `shooter/blast.gd` transfiere la cadencia de marcha o las velocidades de la caída en curso. En `shooter/ragdoll.gd`, `BALANCE` ubica el centro de masa de cada parte y `impulse` calcula el giro por grupo. Conservá el impulso neto al ajustar la respuesta de las extremidades. Las colisiones con el escenario y la comprobación de charcos comparten `WORLD_MASK`, incluidos muebles, toldos y balcones.
- Probá límites, apoyo, reposo y transiciones con `godot --headless --audio-driver Dummy --fixed-fps 60 -s tests/ragdoll.gd`. Revisá los pesos con `tests/segment_meshes.gd` y la sincronización con `tests/hitbox_animation_sync.gd`.

## Detalle de peatones y carpinterías

- En `people.gdshader` el modelado se aplica antes de la paleta. Mové la raíz del pelo junto con el cráneo y mantené las piezas oculares en el mismo campo de deformación que los párpados. `tests/visual_gallery/profiles.gd` captura los 40 perfiles en un escritorio aislado.
- `crowd.gd` entrega reloj y raíces en el mismo cuadro. Con `direct_phase` activo, R contiene la fase normalizada para los peatones en marcha y conserva el identificador negativo para ragdoll. Para la inclinación al girar, el LOD cercano nativo añade hasta ±3/1024 a INSTANCE_CUSTOM.a. Conservá el redondeo de los siete bits de adornos. `shooter/footing.gdshader` usa una tanda compartida con la fase del apoyo de 1,23 m y el 56 % de ciclo de `scripts/humans.py`.
- `shooter/surround.gd` genera el cerco con tres niveles de índices, compartido por las manzanas en `shooter/district.gd`. `shooter/joinery.gdshader` usa color lineal de instancia y alfa de vértice para oclusión. Las jambas deben quedar fuera del hueco balístico. En los locales, el rojo de los vidrios codifica 2 bits de tipo y 6 de semilla. Mantené el empaquetado sincronizado con `shooter/glazing.gdshader` y conservá B y A para el identificador.
