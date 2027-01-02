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
1. **Ingresos**: vidrieras que antes tenían cuatro paños intercambiables pasan a tener un acceso con hoja, umbral, tiradores y remate identificable. Aparejos radiales de piedra; carpintería y banderola de madera; toldo de lona a dos tonos; o dintel metálico. Una cara por edificio, sólo dentro del radio central de 72 m. El checkpoint usó la tanda opaca de cada celda; la segunda variante trasladó únicamente las superficies visibles del acceso a una tanda común sin sombras. Sin materiales nuevos, física ni llamadas al generador aleatorio. No se alteran carteles ni aberturas.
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

### Primer checkpoint d32ac29 (antes de reducir el coste)
- Paquetes reales antes → después: Web completo **46.476.944 → 46.481.280 B**; inicial **522.536 → 526.872 B** (+4.336); distrito **45.954.524 B**, idéntico byte por byte. Windows **85.673.704 → 85.678.040 B**. Comparación por entrada: mismos nombres, 314 en Web y 381 en Windows. Sólo difieren `people.gdshader`, `shooter/district.gdc` y `shooter/paving.gdshader`.
- WebGL2 de software, calles estáticas (primitivas por fotograma, incluyendo pasadas del motor). Distrito: **37.272 → 40.932**, llamadas **57 → 57**; entrada: **31.340 → 34268**, **40 → 40**; esquina: **31.372 → 34.300**, **42 → 42**; los tres planos de vestuario: **65.570 → 65.570**, **3 → 3**. El decorado sí cuesta triángulos; no se lo contabiliza como gratuito por mantener las llamadas de dibujo.
- Tiempo real entre callbacks rAF en navegador (no GPU timers): 4 recorridos quietos A/B/B/A, 36 intervalos por pasada = 72 por versión, después de al menos 32 fotogramas de calentamiento y ocho rAF adicionales, sin capturas en el período. Mediana/p95/p99 base: **224,0, 369,2, 474,0 ms**; candidata: **218,2, 477,9, 501,6 ms**. Son dos corridas por variante en Chromium 159/SwiftShader virtual, no una medición de GPU física ni prueba concluyente de equivalencia. La celda de escena emite un aviso de que la oclusión no está compilada en Web; estaba igualmente presente en A y B.
- Web: portada y Configuración en 900×550 y 390×844 emulado. Se abre el panel con F2 y se vuelve con Escape; la imagen de portada tras volver es igual píxel por píxel. Consola: sin error de script/shader. El observador no pulsó Jugar.

### Antes de publicar
Repetir la galería en Windows nativo, Forward+, RX 6600 a 1080p y perfiles Alto/Ultra. Comparar con base en la misma sesión, equipo y ruta; si la carga extra de arquitectura hace superar el presupuesto, simplificar/subdividir el detalle sin modificar los controles ni presets. No trasladar el resultado SwiftShader a Windows. Validar aparte recorrida de 900 peatones y sus LOD en hardware real.

## Segunda iteración: recortar caras y pasadas, no la identidad de la calle

- **Hipótesis.** La primera variante añadía 3.660 primitivas en la vista de distrito (+9,8 %) pese a conservar 57 llamadas. Los perfiles temporales de WebGL de software también mostraron mucha dispersión: las dos tiradas de la base (sin cambios de contenido) dieron p95 de 465,2 y 244,0 ms. El p95 que empeoró no se atribuyó sólo a los triángulos: podía haber colas del navegador/planificador. Se conserva el checkpoint para medirlo junto a la base y el ajuste.
- **Intervención C.** El marco estaba contra la pared, pero los listones se enviaban como cubos completos también a las pasadas de sombra. Ahora se emite la cara visible; se conservan lados en marcos/tiradores, cara superior y cara inferior del toldo, y espesor en el dintel. Todo el detalle de los ingresos usa *un* MultiMesh opaco de quads compartido y el material ya existente; no proyecta sombras duplicadas bajo las marquesinas. El resto de la arquitectura conserva sus sombras. Se genera una sola vez, sin procesado por fotograma.
- **Coste geométrico en WebGL2.** Distrito: 37.272 primitivas base → 40.932 en el primer checkpoint → **37.570 en C** (sólo +298 sobre base). Las llamadas pasan de **57 → 57 → 58**. Entrada: 31.340 → 34.268 → **31.638**, 40 → 40 → 41 llamadas. Esquina: 31.372 → 34.300 → **31.670**, 42 → 42 → 43 llamadas. La pasada nueva reduce en **91,9 %** las primitivas *añadidas* en el distrito, sin recortar población, alcance de la cámara ni resolución.
- **Revisión de forma.** Se inspeccionaron las tres vistas de calle lado a lado contra el primer checkpoint: puerta, escalón, remates y franjas siguen presentes. Se conservaron idénticos los RGB del **99,79 %** de los píxeles en la entrada, **99,68 %** en la esquina y **99,88 %** en la calle, a 768×432. La diferencia restante incluye la sombra omitida y el pequeño espesor de los herrajes.
- **Artefactos.** Segunda variante: 314 entradas Web / 381 Windows; siguen cambiando sólo tres recursos. Paquete web completo 46.482.208 B, menú 527.800 B (**+5.264 B** respecto de la base), distrito 45.954.524 B idéntico, paquete Windows 85.678.968 B. El vestuario no cambia entre las dos candidatas.

### Comparación alternada de tres variantes
Se mantuvo el mismo motor, reloj (performance.now entre callbacks rAF), navegador y cámara a 768×432 en SwiftShader. Orden **ABC / CAB / BCA**, un ejemplar por variante en cada posición. Nueve corridas sin jugadores ni sesiones simultáneas. Se descartaron los primeros 32 cuadros de la escena y 15 intervalos rAF de calentamiento; luego se recogieron 60 intervalos por pasada (**180 por variante**). Mediana / p95 / p99 de los intervalos, en ms:

- A (base 109c191): **217,5 / 428,8 / 454,6**. P95 de las tres tiradas: 410,3, 431,8, 435,7.
- B (primer checkpoint d32ac29): **234,3 / 456,0 / 489,6**. P95 de las tres tiradas: 453,9, 469,2, 437,5.
- C (detalle exterior optimizado): **219,1 / 439,4 / 473,9**. P95 de las tres tiradas: 422,8, 451,0, 457,9.

**Lectura.** El p95 agregado de C fue 2,5 % mayor que en base con este renderizador por software. La reducción geométrica sí es reproducible; las colas de tiempo de rAF no son tiempos GPU y el entorno presenta dispersión entre repeticiones. Se eligió C por su menor coste geométrico entre las dos candidatas y la comparativa visual. No se declara «sin regresiones» ni se publican cifras estimadas de una RX 6600.

Se repitió el menú de la compilación C: 900×550 y 390×844, Configuración → Escape, portada restaurada píxel a píxel y sin errores de script. Se conserva la versión publicada previa. Para habilitar publicación queda comparar en Windows físico con el renderer nativo, 900 peatones y el rango de perfiles reales.
