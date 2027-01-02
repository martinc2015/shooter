# Arte urbano y vestuario · base 109c191 (1.100)

## Punto de partida
- Copia aislada de main; sin usar la PC del usuario.
- Los edificios ya tienen vidrio, marquesinas, aires y balcones. El acceso peatonal y la lectura del uso del local no se distinguen bien: se repiten cuatro paños y pilares casi iguales. El suelo ya usa Asphalt 02 CC0 y nueve panes; no se sustituirá el conjunto ni se duplicarán texturas.
- La ropa ya tiene atlas PBR, costura vertical y una onda uniforme para los pliegues. Falta diferenciar la construcción de las prendas por zona y material cerca de la cámara. La muestra neutral no activa ninguna mecánica.
- Skills utilizadas: shooter-visual-qa, shooter-graphics-profile, shooter-asset-intake, shooter-menu-build-qa.
- Referencias técnicas: [instancing Godot](https://docs.godotengine.org/en/stable/tutorials/3d/using_multi_mesh_instance.html), [materiales físicos Godot](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html). Se emplean componentes originales, sin recursos importados de otros juegos.
- Método: cámaras de calle, ingreso y vestuario; misma semilla y luz entre base y candidata. Validar a escala real de pantalla, los perfiles y el arranque sin partida. Sin afirmar FPS físicos a partir de render virtual.
- Estado inicial: editor Godot 4.7.2 verificado contra el SHA del CI e importación completa. Capturar referencia antes de modificar mallas o materiales.

## Cambios candidatos (sin publicar)
1. **Ingresos**: vidrieras que antes tenían cuatro paños intercambiables pasan a tener un acceso con hoja, umbral, tiradores y remate identificable. Aparejos radiales de piedra; carpintería y banderola de madera; toldo de lona a dos tonos; o dintel metálico. Una cara por edificio, sólo dentro del radio central de 72 m. Se reutiliza la única tanda opaca de cada celda, sin materiales nuevos, física ni llamadas al generador aleatorio. No se alteran carteles ni aberturas.
2. **Calzada**: en el mismo material, con los mapas existentes, el agua responde a la ubicación transversal de la calle: la cuneta conserva la reflexión mientras el centro seco mantiene mayor rugosidad. Se moderó el negro superpuesto de parches y huellas. El cambio no añade muestras de textura ni luces; no es una subida general de la exposición.
3. **Ropa y cabello**: los pliegues de las prendas ya no ondulan igual en toda la superficie. El efecto se concentra donde la manga, el pantalón o la cintura se doblan. La costura sigue y termina en la zona del hombro; en denim azul el desgaste de la rodilla es localizado. El brillo del pelo usa una franja amplia a través de la coronilla y conserva la nuca mate. Son cambios de material, no reemplazos de cabeza, nuevas prendas ni nuevas animaciones. Sin cambios de color del vestuario, anatomía, rig o desplazamiento funcional.
4. **Galería**: `tests/visual_gallery/` documenta seis cámaras; la galería no forma parte de los dos paquetes. Portada, controles, configuración, presets y reglas no fueron modificados.

## Decisiones de revisión
- Mantener los signos y escaparates existentes en lugar de importar kits de edificios redundantes.
- La primera carpintería añadió demasiados pequeños bloques. Se retiraron los remates imperceptibles, se redujeron las juntas del arco y se integraron soportes en las manijas. El toldo corto quedaba bajo la marquesina; su vuelo y su faldón se ajustaron para que se pueda leer desde la vereda.
- La ropa debe seguir pareciendo la misma prenda: se conservan logos, bolsillos, matices y estampados originales. La mejora en cabello es sutil, no una generación nueva de modelos. No se agregó ruido de poros ni otro detalle que sólo se vea con ampliación extrema.
- No se tocó la iluminación global: el defecto comprobado en el asfalto podía tratarse en su material, sin redistribuir luces en todo el barrio.

## Comprobaciones y límites
- Godot 4.7.2 (ed1daf0bf), proyecto importado en copia privada de Linux. El test de portada verificó bytes originales, botones, apertura de Configuración y regreso; el clasificador de hardware aprobó 54/54 casos. Son pruebas diferentes de medir una GPU real.
- Recepción de paquetes verificable: 120 mallas (40 × tres LOD) y la animación se conservan byte por byte. La selección intencionada de tres maniquíes en la galería no sustituye una sesión con los 900 peatones. Sin cambios en la cantidad configurada.
- Pares originales PNG a 768×432, sin retoques: distrito, entrada de taller, esquina con toldo, retrato, torso y cuerpo entero. Misma posición, semilla y luz dentro de cada par. Mallas 01, 07 y 23 en estudio, reloj de marcha fijo en cero. Elementos en sombra y al sol están presentes en la escena urbana. No comparar la galería con una captura de otro renderer.
- No hay GPU Windows ni celular físico en la nube usada. Se generó y comparó el paquete de recursos Windows, pero eso no equivale a ejecutar en Windows ni medir 120 FPS/60 FPS. No se modificó ni inició una partida. No se tomaron timings de primer control del jugador, memoria física, 900 actores o cámara en movimiento; no se verificó una mejora universal ni de FPS físicos.

### Mediciones finales
- Paquetes reales antes → después: Web completo **46.476.944 → 46.481.280 B**; inicial **522.536 → 526.872 B** (+4.336); distrito **45.954.524 B**, idéntico byte por byte. Windows **85.673.704 → 85.678.040 B**. Comparación por entrada: mismos nombres, 314 en Web y 381 en Windows. Sólo difieren `people.gdshader`, `shooter/district.gdc` y `shooter/paving.gdshader`.
- WebGL2 de software, calles estáticas (primitivas por fotograma, incluyendo pasadas del motor). Distrito: **37.272 → 40.932**, llamadas **57 → 57**; entrada: **31.340 → 34268**, **40 → 40**; esquina: **31.372 → 34.300**, **42 → 42**; los tres planos de vestuario: **65.570 → 65.570**, **3 → 3**. El decorado sí cuesta triángulos; no se lo contabiliza como gratuito por mantener las llamadas de dibujo.
- Tiempo real entre callbacks rAF en navegador (no GPU timers): 4 recorridos quietos A/B/B/A, 36 intervalos por pasada = 72 por versión, después de al menos 32 fotogramas de calentamiento y ocho rAF adicionales, sin capturas en el período. Mediana/p95/p99 base: **224,0, 369,2, 474,0 ms**; candidata: **218,2, 477,9, 501,6 ms**. Son dos corridas por variante en Chromium 159/SwiftShader virtual, no una medición de GPU física ni prueba concluyente de equivalencia. La celda de escena emite un aviso de que la oclusión no está compilada en Web; estaba igualmente presente en A y B.
- Web: portada y Configuración en 900×550 y 390×844 emulado. Se abre el panel con F2 y se vuelve con Escape; la imagen de portada tras volver es igual píxel por píxel. Consola: sin error de script/shader. El observador no pulsó Jugar.

### Antes de publicar
Repetir la galería en Windows nativo, Forward+, RX 6600 a 1080p y perfiles Alto/Ultra. Comparar con base en la misma sesión, equipo y ruta; si la carga extra de arquitectura hace superar el presupuesto, simplificar/subdividir el detalle sin modificar los controles ni presets. No trasladar el resultado SwiftShader a Windows. Validar aparte recorrida de 900 peatones y sus LOD en hardware real.
