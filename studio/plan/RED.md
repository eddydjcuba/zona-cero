# Contrato de red y datos

[Plan](PLAN.md) · [M02](M02.md) · [Pruebas](PRUEBAS.md)

## Límite actual

En la alfa, `network.gd:serve` crea ENet para 16 clientes y un `Sim`. El cliente envía movimientos y acciones. El servidor avanza a 30 Hz. Cada dos pasos, `_advance` comprime un bloque común y adjunta una extensión privada para cada destinatario. Desde ZC-05 el mapa registra generaciones y los ejemplares conservan identidad. La lista pública sigue incluyendo posiciones fuera de la vista. La identidad local se vincula al servidor. Es una base para una LAN de confianza. El filtro visual de `arena.gd` no impide que los datos ya hayan llegado.

ZC-08 usa protocolo 6, catálogo 1 y corte de datos 2. Actualizar cliente y servidor juntos. Solo el dueño recibe `inventory` con masa, casillas, equipo e identificadores. El servidor resuelve `unload` como operación discreta y calcula los contadores. Cada unidad conserva su origen y revisión. Las unidades sin identidad reciben una derivada de vida, tipo e índice.

Antes de actualizar, detener el servidor y copiar el directorio completo. Abrir una copia con la nueva versión convierte las fichas del formato 1 y protocolo 5 en una generación conjunta, incluso para jugadores desconectados. Para volver, detener el servicio y abrir otra copia intacta con ZC-07. Los cambios posteriores a la copia quedan fuera de esa restauración. No mezclar generaciones ni usar una carpeta migrada con el servidor antiguo.

ZC-07 sustituye las escrituras separadas por una publicación conjunta en `save_store.gd`. El protocolo de red se mantiene en 5. Véase la garantía y la restauración más abajo.

Lo siguiente especifica objetivos de implementación, no API existentes.

## Identidad y ámbito

| Clave propuesta | Vida útil y regla |
| --- | --- |
| `mode`, `world_id` | Delimitan el mundo. Entrenamiento es local. Survival persiste. Una ronda nunca abre los archivos de Survival. |
| `round_id` | Solo en Battle Royale. Cambia cada ronda. Descartar mensajes de la anterior. |
| Sesión, personaje, `life_id` | El servidor liga conexión e identidad. La conexión puede cambiar sin cambiar de vida. Una nueva vida invalida controles y reclamos antiguos. |
| `spawn_id`, `def_id` | Ubicación de producción estable y tipo de catálogo. Reordenar un mapa o traducir un nombre no cambia estas claves. |
| `item_id` | Ejemplar o pila única que viaja entre destinos. No se reutiliza al reponer el punto. |
| `container_id`, `slot`, `rev` | Recipiente, casilla y revisión creciente al confirmar. Suelo, manos, ropa, cadáver, caja y vehículo usan las mismas reglas de transferencia. |
| `op_id` | Identificador estable de una intención discreta del actor en esa vida. Reintentar mantiene la clave y el contenido. No usar el número de cuadro como identidad de objeto. |

## Flujo de una operación

1. Negociar versión de protocolo, contenido y modo. Verificar el actor por conexión. Separar movimiento continuo descartable de las acciones discretas ordenadas. Limitar el tamaño y número por paso sin perder dos acciones legítimas distintas.
2. Comprobar vida, ámbito y si la operación ya tiene resultado. Repetir el mismo mensaje devuelve el resultado anterior. Reutilizar clave con otro contenido es un rechazo. Acotar el historial y guardar un límite de antigüedad para que un mensaje expulsado de la caché nunca se ejecute de nuevo.
3. Validar existencia, permisos, cantidades enteras positivas, revisiones, manos disponibles, distancia, visión y capacidad final. Para una acción prolongada, reservar al inicio y repetir las condiciones al cierre. Una cancelación libera la reserva.
4. Ordenar conflictos en el servidor, incluyendo daño letal, cierre de acción y caducidad. En el mismo paso resolver daño letal antes de completar una acción de esa vida. Un recurso ya vencido se cierra antes de aceptar otra retirada.
5. Registrar origen, destino, cambio de cantidad, revisiones y resultado como una unidad recuperable. Confirmar al dueño tras asegurar la recuperación. A observadores enviar solo el cambio autorizado. Un rechazo no produce gasto, XP, sonido de éxito ni cambio de revisión.
6. Si falta respuesta, consultar estado o reenviar la misma operación. Descartar respuestas de una vida anterior. Tras reconexión reconstruir desde servidor, nunca desde el arrastre local.

**Ejemplo de prueba.** Hay una botella `item_id=71` en suelo con revisión 8. A y B la piden. Gana A. La revisión del suelo pasa a 9, la mochila de A de 4 a 5 y la de B queda en 2. El reintento de A devuelve el mismo éxito. B recibe «Ya se lo llevaron» y actualiza la vista. Si A muere después, la 71 va al cadáver una vez. En todo instante confirmado hay exactamente una unidad.

**Conservación.** Para cada familia, inicial + producción y entradas de recetas = final en todos los destinos + consumo, ingredientes gastados, desgaste destructivo y caducidades registradas. Una transferencia mueve cantidad, sin emisión. Comprobar también subcomponentes, cartuchos cargados, combustible y volumen.

## Qué recibe cada cliente

| Destino | Recibe | Se excluye |
| --- | --- | --- |
| Dueño | Estado propio, resultado y revisión, acciones posibles, equipo. | Secretos de sesión, datos de soporte, contenido ajeno sin permiso. |
| Observador con visión válida | Pose, silueta, pieza equipada, gesto y efectos perceptibles. | Salud exacta, reservas, contenido de bolsas, mensajes privados, blancos ocultos. |
| Interesado en contenedor | Contenido permitido mientras mantiene acceso, revisión y cambios. | Acceso tras alejarse, morir, perder permiso o cerrar. |
| Oyente sin visión | Categoría, dirección aproximada e intensidad autorizada. | Identidad inequívoca y coordenadas exactas del emisor oculto. |
| Marcador, grupo, chat y voz | Solo campos o canales permitidos a cada destinatario. | Posiciones de rivales y datos de canales ajenos, incluso tras expulsión. |

M02 separa estado personal y de terceros. M05 aplica el límite de visión en el piloto. M10 valida relevancia espacial y bordes en todo el mundo. Comprobar lo que llegó al receptor, además de lo dibujado. Adaptar las aserciones de `tests/net_test.gd` sobre vida ajena y el conteo de `tests/capacity.gd` sin perder la validación de daño ni las 16 conexiones. Una instantánea incompleta se descarta y la siguiente debe recuperar la vista autorizada.

## Garantía de confirmación de ZC-07

Solo un proceso servidor puede escribir una carpeta de mundo. El límite de la alfa es de 16 conexiones simultáneas y 4096 fichas persistentes. Con el cupo de fichas lleno se rechazan identidades nuevas. Las existentes pueden volver.

1. El servidor procesa hasta 16 intenciones fiables por conexión y paso. Después de simular daño y movimiento aplica las operaciones ordenadas. Antes de enviar los resultados o la instantánea siguiente captura mundo v2, fichas activas e inactivas, objetos, revisiones y los últimos 32 resultados por vida.
2. Cada lote de operaciones produce una generación completa, sin intervalo de cambios confirmados pendientes de registrar. Se validan relaciones y límites, se escriben dos temporales dentro de la carpeta del mundo y se vacían los búferes. Se publica primero el archivo `.cut`, después la marca `.commit` con SHA256, y se releen ambos para compararlos con los bytes validados. El formato del corte es 1, catálogo 1, protocolo 5, Survival en arena. La huella detecta corrupción accidental. Un escritor malicioso queda fuera de la garantía.
3. Solo entonces se permite enviar RESULT. Sin respuesta, una operación puede haber quedado entera antes o después del corte. Reintentar con igual identidad, vida, número y contenido devuelve el resultado guardado dentro de la ventana. Una operación expulsada se rechaza sin aplicarla. La reconexión recupera el estado del servidor. Si falla la escritura, se bloquean nuevos cambios, se informa de la indisponibilidad y se cierra el transporte. No sobrescribir los archivos del fallo.
4. Se conserva la generación completa anterior. Sin acciones discretas, movimiento, disparos y efectos periódicos se guardan cada 240 pasos o al salir. Estos cambios continuos pueden volver al último corte tras una caída. La garantía es ante interrupción del proceso, sin promesa ante corte eléctrico, pérdida física del disco o borrado de una carpeta completa.
5. Al abrir, comprobar la generación más alta. Si solo falta la publicación de su sello y el temporal coincide, completar tras validar. Si faltan componentes, hay corrupción o un esquema incompatible, detener admisiones. No seleccionar una versión antigua en silencio. En una carpeta sin generaciones se admiten solo archivos anteriores reconocibles o una carpeta nueva. La conversión deja los originales intactos. No arrancar el servidor antiguo sobre la carpeta activa.

### Procedimiento para restaurar

Detener el servidor y copiar la carpeta completa en dos ubicaciones independientes. Conservar una como evidencia. En la copia de trabajo, inspeccionar el último par de archivos y su marca. Si se recupera un corte anterior, usar únicamente un par verificado en una carpeta vacía. Para volver al ejecutable anterior usar su respaldo de mapa y todas las fichas previas en otra carpeta limpia. Si hay operaciones posteriores sin reconciliar, mantener el mundo cerrado. Comparar IDs, propietarios, consumibles, vidas e historial con dos cuentas de ensayo antes de reabrir.

## Guardar, restaurar y volver atrás

- Versionar por separado mapa, reglas de contenido, protocolo y esquema de datos. Crear copia aislada y contar IDs por destino. Migrar la copia, validar referencias y límites y repetir la migración para demostrar que no reemite objetos.
- Una propuesta es un corte de generación con manifiesto validado y un registro ordenado y duradero para cambios confirmados entre cortes. Publicar el manifiesto solo con todos sus componentes. No desechar el corte previo mientras se valida el siguiente.
- Al arrancar, recuperar el último corte íntegro y reaplicar resultados posteriores una sola vez. Si no se puede garantizar el estado confirmado, detener la apertura y conservar evidencia. Nunca iniciar un valle vacío sobre datos no reconocidos.
- Ensayar interrupción antes del registro, al escribir cada componente, al publicar y entre confirmación y respuesta. Añadir falta de espacio, esquema posterior, elemento inexistente y revisión repetida. Usar siempre copias sintéticas.
- Para retroceder, detener admisiones, guardar evidencia del fallo y restaurar juntos versión de servidor y copia compatible. Verificar cantidades y dos conexiones antes de reabrir. Si hay transacciones posteriores sin reconciliar, mantener el mundo cerrado y escalar.
- No incluir registros de identidad, tokens ni partidas reales en Git. Medir latencia de escritura y colas. Si no se puede garantizar una operación, informar indisponibilidad sin prometer éxito.

## Salida de la LAN

La beta PC y la cruzada se ensayan en redes de confianza. Para considerar un servicio externo se requiere cerrar [M15](M15.md), con revisión de autenticación, transporte protegido, relevancia, permisos, moderación, carga y restauración. Probar siempre con infraestructura autorizada. El plan no habilita puertos ni contrata servicios.
