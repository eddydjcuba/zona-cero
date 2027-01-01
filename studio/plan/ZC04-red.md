# ZC-04 · Pruebas de trabajo sobre 27dc25b

Windows x64, Godot 4.6.3 estable, LAN de confianza. Ejecutar con
`godot --headless --path . --script res://tests/net_test.gd` y repetir con
`capacity.gd` y `sim_test.gd` en la misma carpeta.

El tipo 5 exige protocolo 3, catálogo 1, survival y arena antes del token.
El tipo 1 anterior se rechaza. El host antiguo ignora el tipo nuevo.
El token y su almacenamiento siguen iguales. No hay migración ni cifrado nuevo.

| Receptor | Campos |
| --- | --- |
| Propietario | Fila propia de Sim.PUBLIC, mag, reserve y mensajes propios |
| Terceros | id, name, bot, infected, x, y, angle, alive, weapon, reload, stance y armor reducido a presencia |
| Marcador | id, name, alive y kills de humanos |
| Sucesos | Uso sin cantidades, bajas y trayectorias. Solo el tirador recibe el ID de impacto. Los demás reciben true o null. |
| Mundo | Loot disponible. La relevancia por visión y distancia queda pendiente en M05 y ZC-37. |

ENet local con pares independientes dentro de un proceso. Pasaron rechazo antiguo y cuatro incompatibilidades sin crear ficha ni archivo, continuidad, identidad repetida, descarte de fragmento incompleto y recuperación. Dos personajes con una unidad de agua cada uno disputaron otra y conservaron tres en total al repetir y reiniciar. Una medicina pasó de 1 a 0, recuperó 5 puntos y el observador recibió el uso sin el mensaje. El disparo dejó 74 de salud en servidor y víctima y 11 cartuchos en el tirador. Pasaron reinicio, baja y reaparición. Simulación con 55 comprobaciones sin fallos.

## Carga local antes de optimizar (protocolo 2)

16 clientes moviéndose y disparando. Cada celda indica p50 / p95 / p99 / máximo.
Se cuenta la carga entregada a ENet con cabecera de aplicación, sin transporte.
La referencia comprime una vez el estado completo del mismo paso y calcula 16 copias.
El cronómetro de avance incluye simulación y envíos, excluye el cálculo de referencia.

| Medida | 3511 ms, 49 muestras, 711 estados | 3531 ms, 50 muestras, 693 estados |
| --- | --- | --- |
| Paso con envío en µs | 8794 / 14892 / 17088 / 17088 | 10341 / 22500 / 36750 / 36750 |
| Bytes comunes de referencia | 49216 / 50416 / 50576 / 50576 | 49888 / 50784 / 50944 / 50944 |
| Bytes personalizados | 46765 / 47818 / 47988 / 47988 | 47287 / 48029 / 48110 / 48110 |
| Fragmentos antes y después | 48 / 48 / 48 / 48 | 48 / 48 / 48 / 48 |
| Memoria estática del proceso en bytes | 24684157 / 24688085 / 24689301 / 24689301 | 24685397 / 24689093 / 24691853 / 24691853 |

Un máximo superó 33,33 ms. Estas muestras cortas no acreditan rendimiento sostenido.
Pendientes la comprobación visual de la cura en dos ventanas y la revisión integrada.
Tras fijar el plazo de desconexión, pasó el reintento rechazado en el mismo canal. Repetición de 3570 ms con 16 clientes, 766 estados y 50 muestras. Paso en µs 8279 / 11610 / 15413 / 15413. Bytes comunes 49392 / 49952 / 50080 / 50080 y personalizados 47118 / 47576 / 47597 / 47597. Siempre 48 fragmentos. Memoria en bytes 24688245 / 24691973 / 24693453 / 24693453.

## Protocolo 3 y revisión gráfica

El servidor comprime el bloque común una vez y añade una extensión privada por conexión. El hilo de guardado recibe copias. La salida espera su finalización antes de actualizar el disco. La prueba fuerza una copia con 73 de salud y exige 74 tras la salida y el reinicio.

Ejecutar tres procesos de Godot desde la raíz con un mismo puerto UDP libre y carpeta temporal vacía sin espacios. Sustituir PORT y DIR. Salidas A.png y B.png.

~~~text
godot --headless --path . --script tests/heal_view.gd -- host PORT DIR
godot --resolution 960x540 --audio-driver Dummy --max-fps 30 --path . --script tests/heal_view.gd -- B PORT DIR
godot --resolution 960x540 --audio-driver Dummy --max-fps 30 --path . --script tests/heal_view.gd -- A PORT DIR
~~~

El paso 240 con escritura síncrona duró 26035 µs. En las dos repeticiones finales duró 4677 y 5580 µs. Las medidas siguientes incluyen un guardado en cada recorrido. Orden p50 / p95 / p99 / máximo.

| Medida | 10564 ms, 155 muestras, 2310 estados | 10558 ms, 155 muestras, 2230 estados |
| --- | --- | --- |
| Paso con envío en µs | 3015 / 4974 / 7292 / 24029 | 3635 / 6250 / 7329 / 7347 |
| Bytes comunes de referencia | 50720 / 53120 / 53312 / 53376 | 50768 / 53936 / 54416 / 54448 |
| Bytes personalizados | 50303 / 52735 / 52839 / 52843 | 50389 / 53108 / 53356 / 53382 |
| Fragmentos antes y después | 48 / 48 / 48 / 48 | 48 / 48 / 48 / 48 |
| Memoria estática en bytes | 24731541 / 24818137 / 24820737 / 24821137 | 24731857 / 24818461 / 24820781 / 24821165 |
