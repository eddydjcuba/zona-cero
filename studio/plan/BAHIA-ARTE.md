# Arte verificable para Bahía del Vigía

[Diseño del mapa](BAHIA-DEL-VIGIA.md) · [Reglas de recursos](../../CONTRIBUTING.md)

El realismo se juzga en una escena Godot a escala de juego. Esta lista distingue un recurso descargado de candidatos investigados. Cada recurso nuevo exige origen, autor, licencia, versión o fecha de descarga, archivos originales, adaptación en Blender, escala, colisión, niveles de detalle y captura dentro del juego. Un modelo encontrado en Internet no se declara utilizable solo por ser gratis.

## Descarga inicial comprobada

| Recurso | Origen y licencia | Estado y uso |
| --- | --- | --- |
| Coastal Cliff 01, glTF con texturas 2K | [Poly Haven, Rico Cilliers y Rob Tuytel](https://polyhaven.com/a/coastal_cliff_01) · [CC0](https://polyhaven.com/license) | Descargado a `art/bahia/coastal_cliff_01/` desde el catálogo oficial de archivos de Poly Haven. Geometría y texturas verificadas contra los MD5 publicados por su API. Candidato a la costa de Puerto Viejo. Pendiente de adaptar escala, orientación, malla de colisión y nivel de detalle. Aún no colocado en el juego. |
| Mountainside, glTF con texturas 2K | [Poly Haven, Dario Barresi y Rico Cilliers](https://polyhaven.com/a/mountainside) · [CC0](https://polyhaven.com/license) | Descargado a `art/bahia/mountainside/` y verificado contra los MD5 de la API oficial. Candidato al macizo del Búnker. Falta adaptar escala, colisión y niveles de detalle. Aún no colocado en el juego. |

Cada descarga incluye `*_2k.gltf`, su geometría `.bin` y mapas `diff`, `nor_gl`, `arm` en `textures/`. Se conserva el original para importar o editar. La licencia CC0 permite su integración y redistribución, pero se registra la procedencia para que cualquier colaborador pueda reconstruir el paquete.

## Candidatos comprobados en catálogo, sin descargar

| Necesidad | Recurso y permiso en su ficha | Revisión antes de integrar |
| --- | --- | --- |
| Costa y muelles | [Coast Line 02](https://polyhaven.com/a/coast_line_02), CC0 | Recortar y componer módulos con puntos de salida del agua. |
| Arbolado | [Pine Tree 01](https://polyhaven.com/a/pine_tree_01), CC0 | Su fuente es muy pesada para multiplicarla. Preparar niveles de detalle e instanciación antes de usarla. |
| Muros de ciudad y base | [Concrete Wall 005](https://polyhaven.com/a/concrete_wall_005), textura CC0 | Aplicar a arquitectura modular original en Blender. Comprobar escala y repetición. |

Quedan por conseguir modelos adecuados de hangares, edificios urbanos, puentes, vías, barcos y mobiliario. Para cada caso se revisará la licencia del archivo concreto, se probará el modelo en Blender y se observará en Godot. Si una pieza gratuita no alcanza la calidad necesaria, se modelará una pieza original y se documentará su fuente. No se incorporará un paquete entero por cubrir una celda del mapa.
