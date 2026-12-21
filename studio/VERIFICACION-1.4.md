# Verificación 1.4 — sustitución de personajes

Revisión propia en Godot 4.6.3 estable, renderizador Compatibility. El equipo de prueba usa ANGLE con Microsoft Basic Render Driver. No hay repositorio Git en esta carpeta, por lo que la revisión de cambios se hizo con búsquedas de referencias, archivos editados, capturas y pruebas ejecutadas.

## Resultado visible

- Bruno, Inés, Darío y Vera usan `models/hd_*.glb` en Bajo, Medio, Alto y Ultra. Los infectados usan la misma familia de mallas con cambio de color.
- `driver_rig.gd` construye un esqueleto de 53 huesos sin malla a partir de `driver_rig.json`. Las poses se inicializan con sus transformaciones de reposo. Esto evita que las clavículas se desplacen hacia el pecho y deformen cuello y ropa.
- Se revisaron las capturas [Supervivientes](../capturas/Supervivientes.png), [Rostros](../capturas/Rostros.png), [Carrera](../capturas/Carrera.png) y [Disparo](../capturas/Disparo.png) tras la corrección.
- El paquete Windows contiene los cuatro GLB nuevos y `driver_rig.json`. La auditoría del PCK desde un directorio externo devolvió `ResourceLoader.exists=true` para los nuevos y `false` para `bruno.glb`, `bruno_base.glb` y una pieza de `models/wardrobe`.

## Pruebas finales

| Estado | Comprobación |
| --- | --- |
| PASS | `--headless --script tests/gait_test.gd`: 246 comprobaciones, 0 fallos; caminar y correr a 15, 30 y 60 Hz. |
| PASS | `--headless --script tests/high_detail_test.gd`: 185 comprobaciones, 0 fallos; cuatro mallas nuevas, esqueleto sin malla y clavículas en rango. |
| PASS | `--headless --script tests/sim_test.gd`: 34 comprobaciones, 0 fallos. |
| PASS | `--headless --script tests/net_test.gd`: clientes, daño PvP, reconexión y reaparición. |
| PASS | `--headless --script tests/capacity.gd`: 16 de 16 sesiones. |
| PASS | `--audio-driver Dummy --script tests/graphics_test.gd`: 82 comprobaciones, 0 fallos; entrada al mapa en los cuatro perfiles. |
| PASS | `--audio-driver Dummy --script tests/play.gd`: movimiento, disparo de 30 a 29 balas, muerte y reentrada observados; tasa de 3 FPS en este equipo sin GPU dedicada. |
| PASS | Exportación Windows Desktop y arranque de `ZonaCero.console.exe --headless --quit-after 30`, código 0. |
| PASS | `ZonaCero-Windows-x64.zip`: 17 archivos; SHA-256 de cada entrada igual al archivo de `PC/`. |
| FAIL | Ninguna de las comprobaciones finales ejecutadas. |
| BLOCKED | Eliminación física de los archivos de personajes anteriores del proyecto. El entorno rechazó automáticamente `Remove-Item` por política. Siguen en `models/`, `models/wardrobe/` y `art/Survivors.blend`, sin referencias de juego y excluidos del PCK. |
| NOT RUN | Prueba de esta versión en móvil o con una GPU dedicada. |

Los modelos nuevos contienen cuerpo y ropa unidos. La selección de vestuario y el agarre articulado de los dedos todavía requieren recursos adicionales.
