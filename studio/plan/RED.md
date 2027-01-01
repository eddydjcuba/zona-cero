# Contrato de red y datos

[Plan](PLAN.md) · [M02](M02.md) · [Pruebas](PRUEBAS.md)

## Límite actual

En la alfa, `network.gd:serve` crea ENet para 16 clientes y un `Sim`. El cliente envía movimientos y acciones. El servidor avanza a 30 Hz. Cada dos pasos, `_advance` comprime un bloque común y adjunta una extensión privada para cada destinatario. Desde ZC-05 el mapa registra generaciones y los ejemplares conservan identidad. La lista pública sigue incluyendo posiciones fuera de la vista. La identidad local se vincula al servidor. Es una base para una LAN de confianza. El filtro visual de `arena.gd` no impide que los datos ya hayan llegado.

`_store` utiliza temporal y renombrado para cada archivo. `flush` escribe mapa y personajes por separado. Un cierre entre escrituras puede dejar partidas de instantes distintos. `_departed` tampoco ofrece una transacción entre el mapa y la persona. La prueba de reinicio normal no cubre una caída intermedia.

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

## Guardar, restaurar y volver atrás

- Versionar por separado mapa, reglas de contenido, protocolo y esquema de datos. Crear copia aislada y contar IDs por destino. Migrar la copia, validar referencias y límites y repetir la migración para demostrar que no reemite objetos.
- Una propuesta es un corte de generación con manifiesto validado y un registro ordenado y duradero para cambios confirmados entre cortes. Publicar el manifiesto solo con todos sus componentes. No desechar el corte previo mientras se valida el siguiente.
- Al arrancar, recuperar el último corte íntegro y reaplicar resultados posteriores una sola vez. Si no se puede garantizar el estado confirmado, detener la apertura y conservar evidencia. Nunca iniciar un valle vacío sobre datos no reconocidos.
- Ensayar interrupción antes del registro, al escribir cada componente, al publicar y entre confirmación y respuesta. Añadir falta de espacio, esquema posterior, elemento inexistente y revisión repetida. Usar siempre copias sintéticas.
- Para retroceder, detener admisiones, guardar evidencia del fallo y restaurar juntos versión de servidor y copia compatible. Verificar cantidades y dos conexiones antes de reabrir. Si hay transacciones posteriores sin reconciliar, mantener el mundo cerrado y escalar.
- No incluir registros de identidad, tokens ni partidas reales en Git. Medir latencia de escritura y colas. Si no se puede garantizar una operación, informar indisponibilidad sin prometer éxito.

## Salida de la LAN

La beta PC y la cruzada se ensayan en redes de confianza. Para considerar un servicio externo se requiere cerrar [M15](M15.md), con revisión de autenticación, transporte protegido, relevancia, permisos, moderación, carga y restauración. Probar siempre con infraestructura autorizada. El plan no habilita puertos ni contrata servicios.
