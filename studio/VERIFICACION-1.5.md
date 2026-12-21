# Zona Cero 1.5 · Personajes

Godot 4.6.3, Compatibility mediante ANGLE y Microsoft Basic Render Driver en Windows x64. Modelado en Blender 4.5.9. Revisión por comparación de los scripts con la copia de partida y por inspección del paquete, sin repositorio Git. SHA-256 del PCK comprobado en el ZIP `ae2148e02144504c6593297574b2bf634b530b5bb962d6fc75213f9bf04684a5`.

## Cambios y responsables

- M · gameplay-programmer trabajó en las poses de `human_pose.gd` y en la animación de `survivor.gd`. El coordinador integró los modelos y el chaleco en esos archivos y ajustó el giro de la muñeca durante la recarga.
- A · El coordinador generó las bases adultas en `art/athletes.py`, la escena `art/Athletes.blend` y los GLB `models/athlete_*`. La cabeza anterior de Vera tenía sombrero integrado. La nueva procede de `art/vera_source.glb`. `art/carrier.py` genera `art/Carrier.blend` y `models/carrier.glb`.
- I · Tras M y A, `people.gd` define las apariencias y ajusta los materiales. `export_presets.cfg` excluye del juego los modelos de trabajo con ropa y el controlador anterior. `project.godot`, `menu.gd`, el comparador y las guías identifican la versión. Las fuentes se documentan en `PC/licencias/Personajes*.txt`.
- Q · Tras I, qa-tester revisó de manera independiente código y capturas. Confirmó la retirada del sombrero e identificó problemas en nuca, mangas y tejido. El coordinador ajustó esas zonas y repitió la revisión visual y las pruebas en la versión final.

## Pruebas

Los comandos base del editor y de exportación están en [README](../README.md). Las pruebas enumeradas terminaron con código 0.

| Estado | Evidencia |
| --- | --- |
| PASS | `tests/high_detail_test.gd` completó 209 comprobaciones de esqueleto, postura, dedos, recarga y ciclo del chaleco. |
| PASS | `tests/gait_test.gd` completó 246 comprobaciones de apoyo y movimiento a 15, 30 y 60 Hz. |
| PASS | `tests/graphics_test.gd` completó 86 comprobaciones con los cuatro perfiles y la nueva familia de modelos. |
| PASS | `tests/cast.gd` produjo las vistas de [frente](../capturas/Supervivientes.png), [espalda](../capturas/Espalda.png), [equipo](../capturas/Chalecos.png) y [recarga](../capturas/Recarga.png). |
| PASS | `tests/route.gd -- --carrier --ultra --personaje=vera` colocó a Vera en un punto real de botín, ejecutó la recogida y simuló el agotamiento de la protección. La pieza pasó de ausente a visible y de nuevo a ausente con valores 0, 100 y 0. |
| PASS | `tests/play.gd -- --personaje=vera` mostró disparo de 30 a 29 balas, desplazamiento de 2,53 m, muerte, reentrada y cierre normal. El registro puntual fue de 2 FPS por software. |
| PASS | `tests/sim_test.gd` completó 34 comprobaciones. `tests/net_test.gd` comprobó dos clientes ENet, daño, bajas y reconexión. `tests/capacity.gd` conectó 16 de 16 sesiones. |
| PASS | En un directorio externo se cargaron desde el PCK los cuatro personajes de 53 huesos y el chaleco. Vera entró en entrenamiento. El cierre normal por señal con el PCK no mostró avisos. Los 17 archivos del ZIP coinciden con PC por SHA-256. |
| FAIL | Ninguna prueba funcional final falló. El cierre forzado del ejecutable con `--quit-after 12` emitió un aviso de objetos pendientes. |
| BLOCKED | Ninguno para esta entrega. |
| NOT RUN | Móvil, GPU dedicada y revisión visual con dos clientes remotos. |

La base lleva camiseta y pantalón corto opacos fijos. Solo el chaleco se equipa sobre el cuerpo. La animación de recarga representa el gesto, sin un cargador independiente en la mano. El ajuste de dedos y cuello aún puede mostrar pequeñas intersecciones en primer plano. No se implementó un inventario general de prendas.
