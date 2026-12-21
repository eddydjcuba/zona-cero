# Zona Cero 1.1 · Revisión para Windows x64

El objetivo de esta entrega es mejorar el realismo visual y sonoro sin cambiar la simulación PvP. Se eligió Alto de inicio para perfiles nuevos. No hay detección automática del hardware. El personaje y los vehículos conservan formas estilizadas.

## Reparto de trabajo

| Tarea | Responsable | Depende de | Archivos | Evidencia |
|---|---|---|---|---|
| T1 · Escenario | Coordinación | 1.0 | art/build.py, art/ZonaCero.blend, models/, public/materials/, materials.gd, forest.gd | 25 modelos y 33 imágenes de materiales |
| T2 · Suelo | ground y groundscan, en secuencia | T1 | terrain.gd | Cruce y bosque renderizados |
| T3 · Locomoción | gait y proportions, en secuencia | 1.0 | survivor.gd, tests/gait_test.gd | 246 comprobaciones |
| T4 · Sonido y efectos | Equipo de audio, effects y coordinación | T3 | sound.gd, tests/audio_test.gd, effects.gd | Mezcla y recorrido |
| T5 · Perfiles | visualsettings y coordinación | T1–T4 | menu.gd, graphics.gd, optics.gdshader, arena.gd, main.gd, project.godot | Cuatro perfiles y controles individuales |
| T6 · Integración | Coordinación | T5 | tests/graphics_test.gd, tests/route.gd, tests/play.gd, capturas/, PC/, README.md, studio/PROJECT.md | Pruebas, vídeo, documentación y ZIP |
| T7 · Revisión | review11 y coordinación | T5–T6 | Solo lectura | Revisión de riesgos y pruebas de integración |

El equipo comparó los cambios con la versión anterior. El mapa, la simulación, la red, el HUD y la escena principal permanecen intactos. El menú guarda las opciones en el perfil local. Cambiar de calidad modifica el detalle decorativo y la iluminación. Las colisiones y posiciones de los árboles principales se conservan.

## PASS

- Godot 4.6.3 con Compatibility sobre ANGLE y Microsoft Basic Render Driver. Importación y exportación sin errores. Se verificaron los 13 archivos de ZonaCero-Windows-x64.zip frente a PC mediante SHA-256.
- Gráficos, 78 comprobaciones. Se probó la flecha del menú, el guardado de Ultra, la restauración de configuraciones personalizadas y la compatibilidad con los ajustes anteriores. Se cargaron los cuatro perfiles con las resoluciones y los niveles de antialiasing correspondientes. Tras la revisión independiente se añadieron cinco verificaciones de la torre. Al pasar detrás del mástil, la base se mantiene y la parte superior deja ver al personaje. Al salir vuelve a mostrarse.
- Marcha, 246 comprobaciones a distintas velocidades y frecuencias. Audio, 70 comprobaciones por ejecución en tres repeticiones consecutivas. Pico de 0,841 con 16 disparos simultáneos. La primera medición bajo carga había capturado silencio. La prueba ahora espera a recibir 240 ms de muestras.
- Simulación, 34 comprobaciones. Red local, nueve escenarios incluyendo daño, muerte, reconexión y reaparición. Prueba de 16 sesiones simultáneas en el mismo PC. En otra prueba se conectaron dos clientes del ejecutable exportado al servidor dedicado de Windows.
- Entrenamiento con ventana. Se observó la entrada al mapa, la recogida del fusil, el disparo de 30 a 29 cartuchos, el desplazamiento, la muerte provocada por la prueba y la reaparición. El ejecutable exportado cargó el mapa y el shader en una ejecución separada. Se verificó el cierre normal del menú mediante la señal de ventana sin avisos de recursos pendientes en el registro detallado.
- Comparar.html en Edge. Imágenes de 1280 × 720 verificadas y desplazamiento del separador con teclado. Recorrido.mp4 contiene una secuencia controlada en Ultra con un infectado y audio estéreo del motor. Se revisaron fotogramas y sonido. Godot tardó 79 segundos en generar 335 fotogramas a 30 FPS para el vídeo.

## FAIL

La fluidez en Alto resulta insuficiente para PvP en este equipo sin aceleración gráfica. Se observaron 5 FPS durante el desplazamiento en una ejecución del entrenamiento a 1280 × 720. Es una muestra puntual.

## BLOCKED

Sin bloqueos para entregar la compilación local.

## NOT RUN

Rendimiento con GPU dedicada, controles en dispositivo móvil, pruebas de combate PvP junto a la torre, partidas entre equipos físicos y despliegue en Internet. La prueba de capacidad local no mide la latencia de una red externa. El servidor está pensado para una red de confianza.
