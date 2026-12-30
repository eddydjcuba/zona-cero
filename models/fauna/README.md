# Enemigos de Bahía · Survival local PC

Solo hay infectados. Los nombres de archivo de los tres uniformes identifican la ropa de origen y no habilitan personajes humanos. La población de prueba mantiene 22 plazas. Diez son zombis y las otras doce se reparten por igual entre cuatro mutantes. El plan de territorios y botín sigue pendiente.

| Enemigo | Base CC0 de Grab3D | Movimiento y ataques |
| --- | --- | --- |
| Caminante | [Mecánico](https://grab3d.com/models/characters/mechanic/) · saqueador.glb | Arrastra los pasos, abre los brazos y muerde |
| Corredor | [Soldado](https://grab3d.com/models/characters/soldier/) · vigilante.glb | Persigue inclinado y araña con el brazo derecho |
| Pesado | [Bombero](https://grab3d.com/models/characters/firefighter/) · sanitario.glb | Alza las dos manos antes del mazazo |
| Rastrero | [Lobo](https://grab3d.com/models/creatures/dire-wolf/) | Mordida o salto de cuatro metros |
| Vocero | [Monstruo](https://grab3d.com/models/creatures/horror-monster/) | Zarpazo o grito que alerta a otros infectados visibles hasta 65 metros |
| Coraza | [Licántropo](https://grab3d.com/models/creatures/werewolf/) | Embestida que se interrumpe al chocar o golpe frontal |
| Salobre | [Cocodrilo](https://grab3d.com/models/animals/crocodile/) | Barrido circular o escupitajo que deja un charco durante tres segundos |

## Producción

Las siete descargas originales declaran CC0-1.0 en los metadatos. [Manifiesto con URL y SHA-256](sources.json). Los tres uniformes y el licántropo incluyen los ciclos originales walk y run. En los otros tres modelos el script de Blender añade huesos y pesos. Las poses de ataque y reacción se calculan en Godot mediante [fauna_actor.gd](../../bahia/fauna_actor.gd) y [biped_motion.gd](../../bahia/biped_motion.gd). No hay clips de captura de movimiento para los ataques.

Para regenerar los GLB, descarga los siete archivos originales de source en un directorio externo, sin cambiar sus nombres. Verifica las huellas sha256. Desde la raíz del repositorio, ejecuta `blender -b -P art/fauna.py -- CARPETA` con Blender 4.5.3. Reimporta en Godot 4.6.3 y comprueba los materiales extraídos. Los GLB de juego tienen aproximadamente 48 000 triángulos cada uno.

## Pruebas

- `godot --headless --path . --script res://tests/fauna_combat_test.gd` comprueba el combate con reloj fijo y paredes físicas.
- `godot --path . --script res://tests/fauna_visual.gd` guarda capturas en user://. Añade `-- --demo` para ver el banco de poses a 24 pasos por segundo con `--fixed-fps 24` antes de `--script`. Las poses se reproducen en el sitio, sin aplicar daño.
- `godot --path . --script res://tests/bahia_local.gd` reúne una copia de cada tipo alrededor del jugador durante la captura de prueba. No cambia los puntos de aparición de la simulación.

Los tiempos, el alcance y los daños se detallan en el [contrato de fase 2](../../studio/plan/BAHIA-SURVIVAL.md). No se han sustituido los personajes del entrenamiento ni del servidor.
