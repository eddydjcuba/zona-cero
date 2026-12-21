# Zona Cero 1.3 | Personajes y vestuario modular

## Resultado observable

- Bruno, Inés, Darío y Vera tienen rostro, complexión, pelo y equipo propios. La partida usa sus variantes vestidas.
- Marcha, carrera, puntería, retroceso y recarga usan un esqueleto humano de 53 huesos. La postura del arma cambia según el tipo.
- Cada personaje tiene un cuerpo completo independiente en `models/*_base.glb`. Las prendas y el equipo están en `models/wardrobe/` y conservan el mismo esqueleto. `people.gd` los consulta por personaje y ranura.
- `PC/Probar personajes.cmd` permite elegir una apariencia para entrenar. El inventario de ropa, su botín y la elección en el menú o en red siguen pendientes.

## Archivos y propósito

| Archivos | Propósito |
| --- | --- |
| `art/people.py`, `art/Survivors.blend`, `models/*_base.glb`, `models/wardrobe/` | Cuerpos completos y piezas de ropa editables por personaje. |
| `art/kit13.py`, `art/arms13.py`, `art/Equipment.blend`, `models/held_*.glb` | Equipo y armas creados en Blender. |
| `people.gd`, `survivor.gd`, `human_pose.gd`, `clothing.gdshader` | Catálogo, rig, marcha, manos, retroceso y materiales. |
| `arena.gd`, `main.gd`, `effects.gd` | Apariencia estable en red y destello desde la boca del arma. |
| `tests/wardrobe_test.gd`, `tests/cast.gd`, `tests/route.gd` | Validación de recursos y capturas desde las poses del juego. |
| `PC/licencias/Personajes.txt`, `README.md`, `PC/LEEME.txt` | Origen CC0, uso y límites de la entrega. |

## Verificación

| Estado | Comprobación y evidencia |
| --- | --- |
| PASS | `tests/sim_test.gd` con 34 comprobaciones y 0 fallos. |
| PASS | `tests/net_test.gd` con ENet en puerto temporal y reconexión. |
| PASS | `tests/capacity.gd` con 16 de 16 sesiones y 759 estados. |
| PASS | `tests/gait_test.gd` con 246 comprobaciones y 0 fallos a 15, 30 y 60 Hz. |
| PASS | `tests/wardrobe_test.gd` con cuerpos completos, rig de 53 huesos y piezas independientes. |
| PASS | `tests/graphics_test.gd` con 82 comprobaciones, 4 perfiles y 0 fallos. |
| PASS | `tests/play.gd` entró en entrenamiento, disparó, se movió, murió y reapareció. El ejecutable Windows entró también en entrenamiento desde el PCK. |
| PASS | `tests/cast.gd` y `tests/route.gd` capturaron cuatro personajes, marcha, carrera, disparo y un recorrido de 11 s con audio. |
| PASS | El paquete Windows se exportó y cargó las 71 comprobaciones de vestuario desde el PCK. `ZonaCero-Windows-x64.zip` verificó por SHA-256 sus 15 archivos. |
| FAIL | Ninguna de las comprobaciones aplicables falló. |
| BLOCKED | Ninguna comprobación aplicable quedó bloqueada. |
| NOT RUN | `python scripts/validate.py` y `python -m unittest discover -s tests -v` pertenecen al repositorio del toolkit. Esta instalación del juego no tiene `scripts/validate.py` ni tests Python. |
| NOT RUN | Compatibilidad y rendimiento en un teléfono real y en una GPU dedicada. |

Una revisión independiente ejecutó la prueba de marcha con los cuatro personajes y encontró que el retroceso de un disparo lejano podía quedar pendiente hasta acercarse al tirador. Se corrigió en `arena.gd`. La revisión final de imágenes y recursos se realizó en la sesión principal.

## Límites

Las apariencias se determinan localmente en entrenamiento o por identificador en red. Las prendas exportadas aún no son objetos del inventario. La geometría humana y sus materiales mejoran el detalle actual, pero el juego todavía no alcanza fotorrealismo en todas las escenas. La captura se ejecutó en un equipo que usó el renderizador ANGLE por falta de soporte OpenGL 3.3 en su controlador.
