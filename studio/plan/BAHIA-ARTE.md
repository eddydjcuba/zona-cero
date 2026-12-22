# Arte verificable para Bahía del Vigía

[Diseño del mapa](BAHIA-DEL-VIGIA.md) · [Reglas de recursos](../../CONTRIBUTING.md)

El realismo se juzga en una escena Godot a escala de juego. Esta lista distingue un recurso descargado de candidatos investigados. Cada recurso nuevo exige origen, autor, licencia, versión o fecha de descarga, archivos originales, adaptación en Blender, escala, colisión, niveles de detalle y captura dentro del juego. Un modelo encontrado en Internet no se declara utilizable solo por ser gratis.

## Descarga inicial comprobada

### Calzadas de la isla

Los cinco puentes siguen las curvas del asfalto al nivel del suelo. Las cerchas laterales y apoyos se generan en `bahia/puentes.gd` con acero pintado y hormigón del proyecto. Los extremos usan [Concrete Road Barrier 02 de Amal Kumar](https://polyhaven.com/a/concrete_road_barrier_02), [CC0](https://polyhaven.com/license), glTF 2K original a escala 1 en `models/bahia/concrete_road_barrier_02/`. Cinco archivos verificados por MD5. [Vista de la entrada](../../capturas/PuenteIsla.png). La colisión lateral simplificada protege el paso a nivel del suelo. Quedan pendientes los vehículos y el tiro en red.

Godot genera las mallas planas y su colisión a partir de las curvas de `bahia/rutas.gd`. El asfalto mide 12 m y las pistas 6 m. [Captura del cruce](../../capturas/CruceIsla.png).

Los originales JPG 2K de [Asphalt 02 de Rob Tuytel](https://polyhaven.com/a/asphalt_02) y [Gravel Road de Amal Kumar](https://polyhaven.com/a/gravel_road) están en `bahia/` bajo [CC0](https://polyhaven.com/license). Se verificaron contra los MD5 del catálogo. El material añade pintura, arcenes y rodadas.

| Recurso | Origen y licencia | Estado y uso |
| --- | --- | --- |
| Coastal Cliff 01, glTF con texturas 2K | [Poly Haven, Rico Cilliers y Rob Tuytel](https://polyhaven.com/a/coastal_cliff_01) · [CC0](https://polyhaven.com/license) | Original en `art/bahia/coastal_cliff_01/`, verificado contra MD5 de su API. Copia importable en `models/bahia/coastal_cliff_01/` y tres instancias en la vista aislada B7. La escala original ronda 92 × 11 m. Aún faltan colisión propia, ajuste de orientación en Blender y niveles de detalle; no es cobertura de juego. |
| Pine Sapling Small, glTF con texturas 1K | [Poly Haven, Rico Cilliers y Rob Tuytel](https://polyhaven.com/a/pine_sapling_small) · [CC0](https://polyhaven.com/license) | Descargado del catálogo oficial a `models/bahia/pine_sapling_small/`; los ocho archivos coinciden con sus MD5 de API. La escena contiene tres variantes; seis grupos se colocan en la vista B7. Falta optimizar mallas, fijar colisión de tronco y preparar niveles de detalle antes de integrarlo en Survival. |
| Mountainside, glTF con texturas 2K | [Poly Haven, Dario Barresi y Rico Cilliers](https://polyhaven.com/a/mountainside) · [CC0](https://polyhaven.com/license) | Descargado a `art/bahia/mountainside/` y verificado contra los MD5 de la API oficial. Candidato al macizo del Búnker. Falta adaptar escala, colisión y niveles de detalle. Aún no colocado en el juego. |

Las descargas conservan el glTF, su geometría `.bin` y las texturas que exige cada escena. La licencia CC0 permite su integración y redistribución, pero se registra la procedencia para que cualquier colaborador pueda reconstruir el paquete.

## Candidatos comprobados en catálogo, sin descargar

| Necesidad | Recurso y permiso en su ficha | Revisión antes de integrar |
| --- | --- | --- |
| Costa y muelles | [Coast Line 02](https://polyhaven.com/a/coast_line_02), CC0 | Recortar y componer módulos con puntos de salida del agua. |
| Arbolado | [Pine Tree 01](https://polyhaven.com/a/pine_tree_01), CC0 | Su fuente es muy pesada para multiplicarla. Preparar niveles de detalle e instanciación antes de usarla. |
| Muros de ciudad y base | [Concrete Wall 005](https://polyhaven.com/a/concrete_wall_005), textura CC0 | Aplicar a arquitectura modular original en Blender. Comprobar escala y repetición. |

Quedan por conseguir modelos adecuados de hangares, edificios urbanos, puentes, vías, barcos y mobiliario. Para cada caso se revisará la licencia del archivo concreto, se probará el modelo en Blender y se observará en Godot. Si una pieza gratuita no alcanza la calidad necesaria, se modelará una pieza original y se documentará su fuente. No se incorporará un paquete entero por cubrir una celda del mapa.
