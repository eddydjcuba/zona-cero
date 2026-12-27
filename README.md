# Zona Cero 1.5

Alfa jugable de supervivencia PvP en tercera dimensión con cámara isométrica, para Windows x64. [Guía del jugador y del servidor](PC/LEEME.txt).

## Trabajar en Zona Cero

1. Abre el [plan por módulos](studio/plan/PLAN.md) y busca la primera fila sin cerrar en la [cola única](studio/plan/PLAN.md#cola).
2. Lee el [contrato para colaboradores e IA](CONTRIBUTING.md) y el [issue de la tarea](https://github.com/eddydjcuba/zona-cero/issues). Reserva tus archivos antes de editar.
3. Comprueba el orden con `python studio/tools/comprobar_plan.py`. Adjunta [pruebas y evidencias](studio/plan/PRUEBAS.md) antes de cerrar.

La prioridad es Survival en PC. [Battle Royale](studio/BATTLE-ROYALE.md) y Android están planificados. Las fichas describen trabajo futuro, no funciones ya disponibles en la alfa.

[Comparar con la versión anterior](capturas/Comparar.html) · [Recorrido en Ultra](capturas/Recorrido.mp4)

Los [cuatro supervivientes](capturas/Supervivientes.png) usan un esqueleto por personaje con 53 huesos y dedos articulados en todos los perfiles. `human_pose.gd` anima directamente el cuerpo y las manos. [Cuerpos, piel y pelo](PC/licencias/Personajes.txt) y [modelos de los bots](PC/licencias/PersonajesHD.txt).

En **Jugar local** pulsa **Personaje** para alternar entre los cuatro civiles. En Bahía mantén el botón derecho para apuntar y dispara con el izquierdo. Suelta el derecho para descansar el arma. C alterna las cuclillas, Z permite tumbarse y levantarse, y WASD permite arrastrarse. Los jugadores empiezan con ropa interior opaca y pelo separado. El banco de animación permite verificar chaqueta y vaqueros sobre los cuatro cuerpos. [Prueba de sustitución](capturas/RopaCivil.png) y [chalecos](capturas/Chalecos.png). El inventario de prendas queda pendiente.

## Desarrollo

Abre `project.godot` en [Godot 4.6.3](https://godotengine.org/download/archive/4.6.3-stable/). F5 inicia el menú. El motor usa Compatibility. El control táctil de movimiento y apuntado es preliminar. Faltan botones táctiles para objetos y pruebas en dispositivos.

- `main.tscn` y `main.gd` conectan perfiles, controles, red y transiciones.
- `sim.gd` resuelve daño, movimiento, saqueo, IA y persistencia. `world.gd` establece ubicaciones, colisiones y puntos de aparición.
- `network.gd` implementa el servidor dedicado y los clientes ENet. El servidor simula 30 pasos por segundo y envía estados comprimidos a 15 Hz. [Documentación de redes de Godot](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html).
- `arena.gd`, `terrain.gd` y `survivor.gd` construyen el entorno ortográfico, los personajes y sus animaciones.
- `menu.gd`, `hud.gd` y `sound.gd` se ocupan de navegación, mapa, indicadores y síntesis de sonido.
- `art/ZonaCero.blend` contiene los modelos editables. El script original `art/build.py` regenera la escena y los 25 GLB de `models/` con Blender en modo de fondo. Ejecutarlo sustituye esos modelos.
- `art/arms13.py` regenera las armas equipadas y `art/Equipment.blend` contiene sus fuentes editables.
- Para regenerar los jugadores usa Blender 4.5.3. El [manifiesto de las bases](art/adults.json) contiene la URL de origen y las huellas SHA-256. Descarga los archivos de CharacterCreator en una carpeta de trabajo, y los dos ZIP CC0 de MakeHuman como `skins01.zip` y `skins02.zip` en esa misma carpeta. Ejecuta `blender -b -P art/adults.py -- CARPETA` y después procesa esos GLB una sola vez con `blender -b -P art/portrait_detail.py` para hornear la oclusión y las máscaras de la cara. Importa el resultado en Godot. Los archivos de trabajo no son necesarios para jugar.
- Para regenerar los cuatro bots civiles con Blender 4.5 y Python, descarga los GLB indicados en [el manifiesto](art/civilians.json) y guárdalos como man.glb, female-mechanic.glb, mechanic.glb y woman-in-sweater.glb. Ejecuta `blender -b -P art/civilians.py -- CARPETA` desde la raíz. `art/handheld.py` genera la lata y botella individuales. El esqueleto auxiliar de agachado está en `art/CrouchRig.blend`.
- `blender -b -P art/carrier.py` genera `art/Carrier.blend` y `models/carrier.glb`.
- `art/rover.py` y `art/lodge.py` generan el todoterreno y ocho módulos de arquitectura. Los archivos editables se encuentran en `art/Rover.blend` y `art/Lodge.blend`. En el juego, `vehicle.gd` asigna materiales a las piezas y `lodge.gd` monta el tejado de cada lugar.
- `art/Field.blend` incluye los modelos de entorno de Poly Haven con las texturas empaquetadas. `art/fieldkit.py` los procesa desde los originales glTF 1K y genera `models/field.glb`. Para regenerarlo, descarga cada glTF de la sección de modelos de PolyHaven.txt con sus dependencias en una carpeta de su mismo nombre y llama a Blender con `-b -P art/fieldkit.py -- CARPETA_PADRE`. `field.gd` distribuye la vegetación y las coberturas de forma independiente.
- `public/materials/` incluye las texturas del entorno, máscaras de plantas y dos panorámicas HDR.
- `graphics.gd` define los perfiles y guarda sus seis parámetros. Se aplican al crear la escena, sin afectar al servidor. `optics.gdshader` ajusta el color y la oclusión en pantalla.
- `materials.gd`, `forest.gd` y `effects.gd` gestionan las superficies, el arbolado y las partículas. `public/materials/` contiene texturas de [Poly Haven](https://polyhaven.com/license). El inventario está en [PolyHaven.txt](PC/licencias/PolyHaven.txt).
- `public/` incluye la ilustración, fuentes e iconos. `PC/licencias/` contiene las licencias de los recursos externos.
- `export_presets.cfg` define la exportación. `PC/` reúne los ejecutables, lanzadores, guía y licencias.
- `studio/`, `.agents/` y `.codex/` contienen las herramientas de coordinación de [Codex Game Studio](https://github.com/R3DPL4N3/chatgpt-game-studio) instaladas desde 13df3b9.

## Comandos desde la raíz

```powershell
$godot = "$env:LOCALAPPDATA\Godot463\Godot_v4.6.3-stable_win64_console.exe"
& $godot --headless --import
& $godot --headless --script tests/sim_test.gd
& $godot --headless --script tests/net_test.gd
& $godot --headless --script tests/capacity.gd
& $godot --headless --script tests/audio_test.gd
& $godot --headless --script tests/gait_test.gd
& $godot --headless --script tests/high_detail_test.gd
& $godot --audio-driver Dummy --script tests/cast.gd
& $godot --audio-driver Dummy --script tests/route.gd -- --carrier --ultra --personaje=vera
& $godot --audio-driver Dummy --script tests/graphics_test.gd
& $godot --audio-driver Dummy --script tests/play.gd
& $godot --audio-driver Dummy --script tests/route.gd -- --detail --ultra
& $godot --headless --export-release "Windows Desktop" PC/ZonaCero.exe
```

Las pruebas gráficas necesitan una ventana activa. Escriben capturas con prefijo `zc15_` o en la subcarpeta `zc15` de la carpeta temporal del usuario. Los ensayos de red usan directorios temporales independientes. La versión Windows incluye el servidor. Para lanzarlo desde otra consola, ejecuta `PC\ZonaCero.console.exe --headless -- --server`.

## Alcance

Un mapa de 128 × 128 metros con nueve emplazamientos, edificios accesibles y partidas continuas. El cliente recibe el estado completo para una red local de confianza. El protocolo aún no tiene protección contra clientes modificados que lean información del mundo. No está preparado para publicarse directamente en Internet. El servidor se ejecuta localmente y no se ha desplegado en la nube.
