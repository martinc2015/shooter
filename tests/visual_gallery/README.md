# Galería estática de arte

Usa los materiales, mallas y edificios del proyecto. No crea jugador, calle transitada, controles ni sesión. Es un instrumento de QA, excluido por los dos presets de exportación.

Con Godot 4.7.2 en un escritorio aislado, desde la raíz:

```sh
godot --audio-driver Dummy --resolution 768x432 res://tests/visual_gallery/gallery.tscn -- --view=near
```

Usar `street`, `near`, `awning`, `cloth`, `people` o `portrait`. El fotograma 32 informa primitivas y llamadas por consola. Mantener cámara, semilla y resolución constantes. Se muestran tres maniquíes estáticos tomados del catálogo y un tramo de cuatro edificios reales. No sirve para estimar FPS de 900 peatones.

Para comparar en Web sin editar el proyecto: hacer **dos copias temporales**. En cada copia poner `gallery.gd` y `gallery.tscn` en la raíz, actualizar allí la ruta del script en la escena y el `run/main_scene` temporal. Importar la copia, exportar con la plantilla Web 4.7.2 y usar el mismo motor para ambos paquetes. El parámetro `?view=portrait` selecciona la cámara. Desactivar audio. Las imágenes y los tiempos se guardan fuera de la carpeta del juego. La portada real se verifica aparte sin modificar el punto de entrada original.

## Ambiente
`--view=ambient` y `--view=sunlit` activan sólo el lote ambiental con el perfil superior de la plataforma, sin iniciar partida ni efectos asociados. Para comparar capturas deterministas en las *copias temporales*, sustituir el identificador `TIME` del shader `shooter/airborne.gdshader` por `capture_time` y declarar `uniform float capture_time = 28.75;` antes de `varying flat float opacity;`. Repetir con tiempo real para verificar el movimiento de la candidata final. La compilación del juego conserva `TIME` intacto.

```sh
godot --headless --audio-driver Dummy -s tests/visual_gallery/ambient_profiles.gd
```

Verifica cantidades por preset, reutilización de lote, ausencia de sombras propias y vector solar, sin generar una partida.
La vista `ambient-close` fija únicamente dos semillas a escala natural para inspeccionar la forma de una hoja y una mota. No representa la densidad del perfil.

## Inspección de los 40 perfiles activos

En Windows ejecutá en escritorio privado con el editor 4.7.2. Reemplazá el primer argumento por la ruta absoluta del ejecutable. El prefijo de salida debe apuntar a una carpeta existente. Se guardan seis PNG de 1920 × 1080 por renderizador.

```powershell
python tests/run_isolated_render.py RUTA_ABSOLUTA_AL_EXE --audio-driver Dummy --path . -s tests/visual_gallery/profiles.gd -- .godot/retratos
python tests/run_isolated_render.py RUTA_ABSOLUTA_AL_EXE --audio-driver Dummy --path . --rendering-method gl_compatibility -s tests/visual_gallery/profiles.gd -- .godot/retratosGL
```

La lámina de rostros usa una proyección ortográfica con perfiles 00 a 39 de izquierda a derecha y de arriba abajo. Los acercamientos usan 01, 07, 10, 22 y 35 con la misma semilla de vestuario para aislar diferencias entre mallas. La galería fuerza detalle de piel para inspección. Medí el rendimiento aparte en la ciudad.

La prueba `render_contract.gd` comprueba los lotes de marcos y el apoyo. Para verificar además la precisión de fase, cadencia y adornos, usá los mismos comandos de arriba con `-s tests/visual_gallery/render_contract.gd`. En headless el motor no devuelve los atributos de instancia de la GPU y esa parte se omite.
