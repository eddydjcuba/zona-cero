# ZC-03 · Revisión en Paso Norte

Trabajo en curso en [#8](https://github.com/eddydjcuba/zona-cero/issues/8). Base de comparación `daf9889`. Presentación en `9b86f33` y prueba ampliada en `07fd95b`. Godot 4.6.3, Windows x64, Compatibility con ANGLE y Microsoft Basic Render Driver. Área de juego de 1280 × 720. La mitad superior de cada lámina es la referencia y la inferior muestra el ajuste.

| Perfil | Zoom cercano | Zoom general |
|---|---|---|
| Bajo | [7 m](Bajo7.jpg) | [14 m](Bajo14.jpg) |
| Ultra | [7 m](Ultra7.jpg) | [14 m](Ultra14.jpg) |

La escena de ensayo coloca las siete mallas existentes en línea frente al jugador sin cambiar `world.gd`. De izquierda a derecha aparecen botiquín, fusil, escopeta, munición, agua, chaleco y comida. Únicamente la munición recibe el indicador porque E la seleccionaría en ese punto. El envase de agua conserva sus dos cuellos y la caja conserva su asa.

## Repetición

Definir `ZC03_FRAMES` con una carpeta de resultados existente. Ejecutar Godot con `--path . --no-focus --audio-driver Dummy --windowed --resolution 960x540 --rendering-method gl_compatibility --script res://tests/ground_items.gd -- --bajo` y sustituir el último argumento por `--ultra`. Para volver a obtener la referencia, usar el mismo ensayo con el código de presentación de la base y añadir `--baseline`.

**PASS** en las 39 comprobaciones de cada perfil. Se mide la cota inferior de los vértices transformados en exterior y en el suelo de madera. La prueba verifica el indicador único, retirada del modelo, pared opaca y recogida por la puerta en ambos sentidos. Tras diez salidas y retornos reaparecen siete representaciones, incluso sincronizando dos veces el mismo estado.

| Serie | Hijos directos al inicio y al final | Total ms | P50 ms | P95 ms | P99 ms | Máximo ms | Pico estático Godot en bytes |
|---|---|---:|---:|---:|---:|---:|---:|
| Bajo antes | 1448 → 1448 | 1288,807 | 131,447 | 144,585 | 144,585 | 144,585 | 96514833 |
| Bajo después | 1448 → 1448 | 1374,121 | 140,584 | 157,043 | 157,043 | 157,043 | 96525383 |
| Ultra antes | 3060 → 3060 | 8222,185 | 842,076 | 972,891 | 972,891 | 972,891 | 129593821 |
| Ultra después | 3060 → 3060 | 6028,533 | 617,377 | 704,574 | 704,574 | 704,574 | 129605695 |

Cada muestra incluye una salida, un retorno y dos esperas de fotograma. Percentiles por rango superior sobre diez muestras. La importación de una copia limpia compartía CPU. Estos tiempos sirven para reproducir el ensayo y no para estimar FPS en una GPU dedicada. La revisión independiente de `9b86f33` examinó imágenes y registros. La ampliación posterior se verificó por autorrevisión. Se mantienen pendientes la revisión integrada y el cierre formal.
