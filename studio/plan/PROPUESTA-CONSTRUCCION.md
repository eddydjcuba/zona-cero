# Construcción en Bahía del Vigía

Propuesta de diseño solicitada por dirección sobre la revisión 9a7f0c2. Solo Survival. Todos los números son hipótesis para pruebas. Se conserva la [cola](PLAN.md#cola) y el orden de [M16](M16.md). ZC-59 depende del cierre de ZC-58. Esta propuesta deja intactas las reservas, los contratos y las escenas.

## La decisión del jugador

Buscar un claro discreto cerca de una ruta de suministros. Cargar recursos o arriesgar varios viajes. Construir hace ruido y revela actividad. Una valla baja protege al agacharse y permite vigilar de pie. Un refugio cerrado oculta mejor el equipo, pero limita la vista y puede ser asaltado incluso con el dueño desconectado. Tras una incursión se puede recuperar la estructura y cambiar permisos. La base nunca funciona como reaparición, zona segura o fuente gratuita de recursos.

## ZC-59 · Primero, una valla

1. Con martillo y materiales en el inventario, elegir **Construir → Valla**. Mostrar silueta, coste disponible y requerido, lado interior, tiempo y obstáculo concreto. Contorno continuo y marca de aprobación si se puede colocar. Rayado, cruz y motivo si falla. Ocultar la silueta fuera del alcance visual. Evitar revelar la posición de un rival oculto mediante el mensaje de rechazo.
2. En PC proponer B para abrir, ratón para ubicar, R para girar 90°, clic para iniciar y Esc o botón derecho para cancelar. En móvil usar selector, toque en suelo, ajustes por pasos, giro, confirmar y cancelar separados. Conservar el movimiento para interrumpir. Desactivar disparo, recarga e inventario durante el trabajo. Al salir exigir una pulsación nueva. Probar botones de al menos 9 mm, texto al 125 % y dos pantallas horizontales según [experiencia](EXPERIENCIA.md).
3. El primer anclaje cae sobre una cuadrícula de 0,25 m. Los siguientes encajan en extremos libres a menos de 0,35 m. Distancia máxima del jugador al centro de la pieza de 2,5 m. Probar apoyo en las cuatro esquinas y el centro, con desnivel total de hasta 0,10 m en terreno seco. Rechazar voladizos, muebles, interiores existentes, vehículos, jugadores, infectados, cadáveres y objetos en el suelo bajo el volumen. La pieza puede tocar su anclaje sin invadir la vecina.
4. Reservar temporalmente la huella y las cantidades al iniciar. Admitir una obra por jugador. Interrumpir por daño, desplazamiento superior a 0,5 m, cambio de herramienta, pérdida de foco, muerte o desconexión. Liberar reservas sin consumir materiales ni desgaste. El ruido ya emitido permanece. La reserva caduca tras la duración de la obra más 2 s. Revalidar al finalizar y cobrar una sola vez al confirmar.
5. Emitir un golpe al comenzar y cada 3 s durante la obra. Radio audible inicial de 28 m. Los infectados investigan el último golpe conforme a la percepción del servidor. Reutilizar grupos existentes, sin crear enemigos ni revelar al constructor a través del mapa.

### Exclusiones antes de permitir el primer anclaje

Marcar en el mapa los polígonos de nacimientos, hospitales, búnker, bases militares, pistas, puertos, estaciones, vías, puentes, carreteras y accesos a agua o suministros críticos. Probar márgenes desde el borde de la huella de 80 m para nacimientos, 15 m para extremos de puentes, 5 m para vías y carreteras, 3 m para puertas y orillas. Aplicar el mayor margen coincidente. Medir suelo disponible por sector antes de fijarlos. El plano de exclusión georreferenciado es una entrega pendiente de diseño de niveles.

Antes de confirmar, probar conectividad con la nueva pieza y todas las puertas privadas cerradas. Cada salida pública debe conservar una ruta peatonal de al menos 1,5 m hasta la red exterior y los puntos esenciales previamente accesibles. Rechazar también la última pieza de varias bases si juntas cierran el paso. Si faltan datos del sector vecino, suspender la colocación sin cobrar. Ensayar La Clínica en el mapa piloto y ambos accesos de Paso Norte en Bahía según [mundo](MUNDO.md).

## ZC-60 · Refugio de una planta y caja

Probar una parcela por propietario y mundo, de 8 × 8 m, centrada en la primera pieza y limitada a 32 piezas, 4 suelos, 2 cajas y 2 puertas. No permitir solapamiento entre parcelas ni reservar suelo sin construir. Liberar la parcela al retirar su última pieza. El propietario puede ampliarla hasta esos límites mediante anclajes. Aplazar pisos altos, generación eléctrica, trampas y torretas.

| Pieza | Dimensiones en metros | Tablones | Clavos | Herrajes | Obra | Resistencia |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Valla | 2 de largo × 1,10 de alto | 3 | 6 | 0 | 8 s | 120 |
| Suelo a ras de terreno | 2 × 2 | 4 | 8 | 0 | 10 s | 240 |
| Pared | 2 de largo × 2,40 de alto | 5 | 10 | 0 | 12 s | 300 |
| Puerta con marco y cierre | 2 de largo, paso libre de 1,20 | 4 | 8 | 2 | 15 s | 180 |
| Cubierta visual del módulo | 2 × 2 | 3 | 6 | 0 | 8 s | 120 |
| Caja cerrable | 1 × 0,60, 6 × 4 casillas | 3 | 6 | 1 | 10 s | 150 |

Una caseta cerrada de un suelo, tres paredes, una puerta, cubierta y caja cuesta **29 tablones, 58 clavos y 3 herrajes**, más 79 s de obra. Validar primero una sola caja. Proponer tablones de aserrado de madera, clavos de ferreterías y herrajes de talleres. Para ensayar ZC-59 usar inventarios de prueba hasta que catálogo, producción, herramientas y desgaste estén disponibles. Objetivo inicial de 2 a 4 viajes en solitario para una caseta. Registrar tiempo real y ajustar pilas, masa y provisión antes de aprobar balance.

Cada pared o marco depende de un borde de suelo. La caja necesita apoyo completo y espacio frontal. La cubierta requiere los cuatro bordes cerrados por marcos o paredes y desaparece en la vista local del ocupante. El corte del tejado jamás elimina la oclusión lateral. Conservar la cubierta para el rival exterior. Prohibir desmontar el único acceso de forma que deje un ocupante encerrado. Una puerta tiene que poder abrirse desde dentro sin credencial. No cerrar si un cuerpo ocupa el paso. En emergencia permitir salir incluso después de perder permiso.

| Rol explícito | Entrar | Depositar y retirar | Construir y reparar | Desmontar y administrar |
| --- | --- | --- | --- | --- |
| Propietario | Sí | Sí | Sí | Sí |
| Constructor | Sí | Solo con permiso de almacén | Sí | No |
| Depositario | Sí | Sí | No | No |
| Visita | Sí | No | No | No |
| Desconocido | Solo por acceso abierto o brecha | Solo en caja forzada | No | No |

La autorización se vincula a identidad persistente por mundo. Ser miembro de una party no concede permisos. La muerte cancela la operación y cierra el panel. Al reaparecer se conserva la titularidad, sin teletransporte ni acceso remoto. Al revocar un permiso se cierra la caja, se borra su contenido de la vista y se rechazan mensajes pendientes. Para interactuar exigir hasta 2 m, visibilidad directa y acceso a la cara útil. No enviar contenido a observadores.

## ZC-61 · Incursión, reparación y abandono

- **Forzar.** Una palanca contra una puerta o caja quita 30 puntos tras 10 s completos de trabajo, cuesta un uso y alerta en 45 m. Se necesitan 60 s para abrir una puerta sana y 50 s para una caja. Una pared exige herramienta pesada y 10 ciclos de 12 s de 30 puntos. Una sola acción activa por pieza. La interrupción pierde el avance del ciclo actual. El daño previo persiste. Un ataque interrumpido libera el objetivo. Un rival ve las astillas y oye golpes, sin descubrir contenido ni nombres.
- **Brecha.** Una puerta rota deja el paso libre. Una caja forzada queda abierta al saqueo hasta su reparación. Si desaparece el suelo que la soporta, mover el contenido una sola vez a restos accesibles sobre terreno firme. Conservar identificadores de objetos. Nunca volcar una segunda copia al romper el cierre.
- **Reparar.** Consumir un tablón y dos clavos por hasta 60 puntos en 8 s. Restaurar una cerradura rota requiere además un herraje. Bloquear reparaciones durante 60 s tras el último daño hostil. Impedir que el propietario desmonte una pieza en combate o una caja con contenido. El deterioro no genera recursos.
- **Retirar.** Solo el dueño, desde la cara interior, con martillo y 10 s sin interrupción. Devolver como máximo la mitad de cada material original multiplicada por la fracción de resistencia restante, redondeando hacia abajo. Exigir espacio para lo recuperado o cancelar. Retirar dependencias antes de desmontar el soporte.
- **Abandono.** Una intervención de mantenimiento en el anclaje cuesta 2 tablones y 4 clavos e inicia 7 días de servicio. Advertir al quedar 48 h y 12 h mediante el panel y el aspecto de la madera. Después restar cada 6 h un 5 % de la resistencia máxima, hasta 5 días más. Usar tiempo UTC del servidor, con recuperación de intervalos pendientes una sola vez al reiniciar. Si el reloj retrocede, congelar el cálculo y registrar incidencia. Pérdida del soporte, incursión y ruina comparten el mismo tratamiento de restos.

## Autoridad e integración futura

El proyecto emplea [Godot 4.6.3 y ENet](../PROJECT.md). El servidor actual de la alfa y Bahía local tienen mapas y reglas de colisión distintos. Antes de certificar multijugador, exigir geometría del mismo mundo disponible en el servidor sin cargar la escena gráfica completa. Mantener los datos fuera de Battle Royale y entrenamiento.

- **Presentación.** Revisar `main.gd`, `hud.gd`, `arena.gd` y el inventario para selección, progreso e interrupción. El visor propone posición, orientación, receta y anclaje. Solo el servidor decide coste, identidad, permisos y resultado. En Godot crear cada pieza con pivote de suelo, anclajes medidos y colisión independiente del arte. En Blender comprobar escala, silueta, deterioro y licencia de uso y redistribución de cada recurso.
- **Mundo.** Revisar `bahia/survival_local.gd` y `sim.gd`. Movimiento, tiro, saqueo, puntos ciegos y navegación deben compartir la misma revisión de puerta o pared. La [consulta volumétrica de Godot](https://docs.godotengine.org/en/4.6/classes/class_physicsdirectspacestate3d.html#class-physicsdirectspacestate3d-method-intersect-shape) detecta solapes en una posición y no evalúa el recorrido del movimiento. Comprobar por separado el paso completo de una puerta. Invalidar las regiones de navegación afectadas y sus recorridos en caché. [AStarGrid2D](https://docs.godotengine.org/en/4.6/classes/class_astargrid2d.html#class-astargrid2d-method-set-point-solid) admite activar o desactivar celdas. Al retirar una pieza recalcular los demás obstáculos de cada celda antes de liberarla.
- **Red y guardado.** Aplicar [RED](RED.md) a `network.gd`. Identificar mundo, base, pieza, soporte, contenedor, actor, vida, operación y revisiones esperadas. Persistir transformaciones ajustadas, estado de apertura, daño, permisos, mantenimiento y contenido. Confirmar en conjunto consumo, ocupación y resultado. Un reintento idéntico devuelve el mismo resultado. Reutilizar identificador con otro contenido falla. La escritura separada de la alfa requiere resolver antes la recuperación entre mapa e inventario. Al cargar, reconstruir dependencias y bloqueos antes de admitir jugadores. Aislar piezas incompatibles y conservar copia recuperable si cambia el mapa.

## Verificación por orden

Cada fila exige la evidencia de [PRUEBAS](PRUEBAS.md) antes de avanzar. Todos los ensayos siguientes están pendientes.

| Etapa | Simulación sin ventana y red | Observación en partida |
| --- | --- | --- |
| ZC-59 | Dos jugadores confirman la misma huella. Solo uno paga. Reenviar, cancelar, desconectar y reiniciar. Verificar el saldo y la colisión. | La Clínica y puentes rechazan el bloqueo. El infectado rodea la valla, el tiro y la visión respetan la altura de pie, agachado y tumbado. |
| ZC-60 | Revocar con caja abierta. Competir por el último objeto, cambiar de vida y reconectar. Comparar identificadores, revisiones y cantidades. | Probar interior y exterior con dos cámaras, salida de emergencia y cierre sobre un cuerpo. Repetir en PC y teléfono físico. |
| ZC-61 | Retirar mientras otro abre. Restaurar antes y después de cada transición de derrumbe. Repetir el intervalo de deterioro y verificar una sola transferencia. | Atacante y defensor oyen y ven el avance. Al ceder el soporte, verificar restos, paso libre, ausencia de paredes invisibles y nueva ruta de IA. |

Cuando se habilite ZC-59, diseño de niveles delimitará las exclusiones y el equipo de jugabilidad preparará una valla con recursos de prueba. Antes de ampliar el catálogo, revisar en conjunto el recorrido de un rival y el balance de la primera pieza.
