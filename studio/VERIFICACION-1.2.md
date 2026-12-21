# Zona Cero 1.2 · Revisión gráfica de Windows x64

La versión 1.2.0 se exportó con Godot 4.6.3 Compatibility. Blender 4.5.9 LTS generó los cuatro archivos de trabajo en art/. Se comparó la carpeta con una copia de 1.1. Se conserva el contenido de sim.gd, world.gd, network.gd, main.tscn, graphics.gd, hud.gd y sound.gd.

SHA-256 de ZonaCero.pck
`191B1E31142A895430CB75F6CFBD0413D7AEFF1C63409C02F79D35823153AF68`

## Reparto y entregables

| ID | Encargo | Responsable | Depende de | Archivos y resultado |
|---|---|---|---|---|
| A | Todoterreno | Arte técnico y coordinación | 1.1 | art/rover.py, Rover.blend, models/rover.glb y vehicle.gd modelan y sombrean el 4×4. Sigue siendo cobertura estática. |
| B | Arquitectura | Arte técnico | 1.1 | art/lodge.py, Lodge.blend, ocho modelos lodge y lodge.gd combinan tejas, chapa, ventanas, buhardillas y equipamiento según ubicación. |
| C | Personajes | Especialista de Godot y coordinación | 1.1 | survivor.gd y clothing.gdshader construyen volúmenes, pliegues, accesorios y materiales de supervivientes e infectados. |
| D | Entorno | Coordinación | 1.1 | art/fieldkit.py, Field.blend y models/field.glb reúnen 12 recursos de Poly Haven. field.gd los distribuye. terrain.gd refina la hierba y el asfalto. art/build.py y ZonaCero.blend actualizan los suministros y conos. |
| E | Integración | Coordinación | A–D | arena.gd conecta los objetos, la iluminación HDR y los carteles. materials.gd incorpora el desgaste del botín. main.gd permite acercar el zoom a 3,5 m de altura visible. menu.gd y project.godot muestran la versión. |
| F | Validación | QA independiente y coordinación | E | tests/graphics_test.gd, play.gd y route.gd comprueban las coberturas, fijan el área de captura y permiten repetir el recorrido. Capturas y comparación en capturas/. |
| G | Entrega | Coordinación | F | PC/, ZIP, README.md y studio/PROJECT.md recogen binarios, instrucciones, créditos y comandos. |

## PASS

- Los comandos de importación, exportación y pruebas indicados en [README.md](../README.md) terminaron con código 0. Las pruebas usaron Windows y el controlador de software de Microsoft con ANGLE. El motor informó del cambio automático a ANGLE por falta de OpenGL 3.3 nativo.
- Simulación 34/34, marcha 246/246 y sonido 70/70. Red ENet 9/9 y prueba de 16 sesiones simultáneas en un equipo. También se ejecutó `godot --headless --main-pack PC/ZonaCero.pck --script RUTA_ABSOLUTA/tests/net_test.gd` con directorio de datos independiente y puerto temporal. Se verificaron daño, muerte, reconexión y reaparición.
- 82/82 comprobaciones gráficas. La revisión independiente detectó que la densidad decorativa afectaba a la elección de rocas de cobertura. Se separó el generador aleatorio y se compararon los modelos y transformaciones de rocas, cajas, bidones y barreras en los cuatro perfiles. Se corrigió además el solapamiento del borde del letrero de Paso Norte.
- Se cargó el entrenamiento del ejecutable exportado. En la prueba con ventana se recogió el fusil, se disparó de 30 a 29 cartuchos, se avanzó 2,53 m y se probó la reaparición tras provocar la muerte desde el ensayo. El cierre de ventana terminó correctamente.
- Nueve vistas de detalle en Ultra con interfaz oculta. El vídeo es un recorrido programado en Godot con la interfaz activa y un infectado. Se revisaron fotogramas y sonido. La grabación duró 136 segundos para producir 11 segundos de vídeo final a 1440 × 810 y 30 FPS. La cámara de prueba guarda los fotogramas del juego a resolución completa aunque la pantalla de Windows esté en vertical.
- El comparador local abrió las seis imágenes en Edge y respondió al teclado. Los 13 archivos del ZIP coinciden por SHA-256 con PC/. Los recursos externos se enumeran en [PolyHaven.txt](../PC/licencias/PolyHaven.txt).

## FAIL

- Se intentó iniciar un segundo servidor en el puerto UDP 27740 mientras otro ya lo utilizaba. El nuevo proceso salió con código 1. Los dos clientes de prueba se conectaron brevemente al servidor que estaba activo y podrían haber dejado dos personajes guardados. No se detuvo ese servidor ni se borraron datos. Las verificaciones aisladas posteriores en puerto temporal pasaron.
- Se observaron 4 FPS en una muestra de entrenamiento con renderizado por software en Alto. Esta tasa es insuficiente para competición en este equipo. Se mantuvo la prioridad de calidad visual.

## BLOCKED

No se verificó el inicio simultáneo de dos servidores en el mismo puerto. La ocupación del puerto no impidió validar el paquete ni el servidor en un puerto temporal.

## NOT RUN

GPU dedicada, equipos físicos separados, móvil y despliegue público. Los modelos se aprecian todavía estilizados en primer plano. Los reflejos usan panorámicas de entorno y no reproducen dinámicamente cada objeto del mapa.
