# Zona Cero · Plan de producción por módulos

**Una tarea abierta para todo el equipo.** Busca en [la cola](#cola) la primera fila sin cerrar. Abre su código para ver el contrato. Si está bloqueada, se resuelve ahí. Si la última está cerrada, no se abre otra por iniciativa propia.

[Reglas para personas e IA](../../CONTRIBUTING.md) · [Mapa](MUNDO.md) · [Interfaz, arte y audio](EXPERIENCIA.md) · [Red y datos](RED.md) · [Pruebas](PRUEBAS.md) · [Rondas](../BATTLE-ROYALE.md)

**Cambio de base aprobado por dirección el 2027-01-02.** Desde ZC-09 trabajar en Bahía del Vigía. Integrar #9 y las aportaciones del panel #10 con los avances de main dentro del punto activo, sin abrir otros IDs. El motivo es evitar versiones divergentes del personaje, inventario y escenario. Conservar la interfaz original, la apariencia adulta y la partida local de Bahía. El entrenamiento pequeño queda como prueba de regresión. Mantener la autoridad y el almacenamiento de servidor verificados hasta migrar el mundo de red con sus propias pruebas. No abrir guardados de arena como si fueran de la isla.

En sustitución del aislamiento de la demo, exigir arranque de Bahía local, prueba de movimiento, controles de inventario, captura del personaje en el panel y repetición de SIM, RED y DATOS además de VISTA y ACCESO de ZC-09. Resolver colisiones de nombres y conservar las evidencias de las dos ramas. La unión no certifica mecánicas posteriores ni amplía por sí sola la capacidad del servidor. Ante regresión volver a la revisión anterior con su copia de datos. Aprobación explícita de la dirección registrada en #29.

**Dirección del mapa.** [Bahía del Vigía](BAHIA-DEL-VIGIA.md) es el destino de 8 × 8 km representado por la imagen facilitada por la dirección. [El registro de arte](BAHIA-ARTE.md) distingue los modelos descargados de los candidatos. La escala actual de 128 × 128 m y las 16 plazas son el punto de partida. Se validará un sector piloto antes de extender el terreno y aumentar la capacidad. Se conservará la opción de evaluar primera persona mediante una prueba específica.

## Qué juego estamos construyendo

Un survival PvP isométrico original. Quieres llegar con vida a la siguiente decisión. En el cruce hay agua y una mochila que pesa. Al norte hay medicina, se oyen pasos tras la valla y un disparo podría atraer infectados. Puedes rodear, negociar, curar a un desconocido o pelear. Si caes, tu cuerpo y tus pertenencias quedan en un valle que sigue activo. Otra persona puede reconocer el lugar y llegar antes que tú.

- **Survival** es la prioridad. Un servidor dedicado gobierna un mundo persistente común, decisiones de riesgo, recursos escasos, identidad por vida y pérdida de equipo. Las normas de visión isométrica evitan ver detrás de una pared por alejar la cámara.
- **Entrenamiento** conserva una entrada rápida sin red, sin consecuencias persistentes y útil para repetir pruebas. Comparte las reglas que le correspondan. Los rivales simulados se identifican como tales.
- **Battle Royale** comparte combate, objetos y escenario. Sesiones efímeras con lobby central de 120 s, despliegue, círculo, eliminación y reinicio. No se transfiere nada a Survival.
- **PC primero, Android previsto desde la primera interacción.** Una misma regla del servidor para ambos. Cada acción debe tener alternativa táctil diseñada. La versión móvil requiere evidencia física antes de declararla compatible.

## Qué existe y qué falta

[Auditoría de bases y prioridades gráficas](AUDITORIA.md) · La tabla siguiente describe la alfa inicial. Para la situación actual consultar las actas de la cola.

Punto de partida auditado en [a6c36de](https://github.com/eddydjcuba/zona-cero/tree/a6c36de) · [proyecto](../PROJECT.md) · [pruebas base](PRUEBAS.md#referencia). Esta cola especifica trabajo futuro. Ningún sistema se considera entregado por aparecer en una ficha.

| Área | Alfa 1.5 observada en código | Diferencia que hay que cerrar |
| --- | --- | --- |
| Mundo | `world.gd` genera 128 × 128 m, nueve lugares, obstáculos, suministros y posiciones iniciales. Los coches sirven de cobertura. | Identidad y rutas, interiores, agua, sectores, fauna, construcción y transporte. |
| Objetos | Siete tipos de suelo, acción de cercanía, contadores, dos armas equipables a la vez y chaleco. Reposición de 45 s y objetos caídos durante 40 s. | Ejemplares únicos, inventario, manos, ropa, peso, saqueo simultáneo y cadáver real. |
| Vida | Pistola inicial, hambre, sed, aguante, botiquines, protección inicial, reaparición y pérdida parcial. | Nacimientos justos, pérdida persistente, heridas, rescate, exposición, fabricación y enfermedades. |
| PvP e IA | Trazas, tres armas, retroceso visual, sonido sintetizado, patrulla y ataque de IA. | Reglas de retroceso y postura, combate cercano, ruido, persecución y hordas. |
| Servidor | ENet, UDP 27740, 16 plazas, 30 pasos/s y 15 estados/s. Envío de estado completo. Archivos de personaje y mapa separados. | Privacidad, consistencia al caer, filtrado espacial, sesiones y protección antes de Internet. Solo LAN de confianza por ahora. |
| Cliente | Windows x64, cuatro apariencias de base deportiva fija y cuatro perfiles gráficos. Entrada táctil parcial. | Interfaz completa, accesibilidad, personalización, preset Android y validación física. |
| Modos | Entrenamiento y red persistente. Battle Royale tiene especificación. | Implementar y verificar dos ciclos de ronda aislados antes de anunciarlo como jugable. |

## Orden de ejecución

Dentro de cada sistema, primero una interacción pequeña, luego su versión en red y por último carga y casos difíciles. La dificultad es relativa, no equivale a días. Se adelantan la identidad de objetos y el guardado porque rehacerlos después de introducir cadáveres y almacenes arriesga el progreso. No hace falta terminar lanchas para evaluar Survival.

| Módulo | Tareas | Dificultad | Resultado al cerrarlo |
| --- | --- | --- | --- |
| [M01 · Objetos e interacción](M01.md) | 01–03 | Baja | La señal de recoger corresponde a un objeto real del suelo. |
| [M02 · Red, identidad y guardado](M02.md) | 04–07 | Alta | Dos jugadores disputan una unidad y el resultado sobrevive a un reinicio. |
| [M03 · Inventario y manos](M03.md) | 08–11 | Media | Puedes llevar, repartir, equipar y dejar provisiones sin duplicarlas. |
| [M04 · Aparición, cuerpo y equipo](M04.md) | 12–15 | Media | Nueva vida, cadáver registrable, desconexión y apariencia coherentes. |
| [M05 · Primera ruta del valle](M05.md) | 16–19 | Media | Paso Norte y La Clínica ofrecen dos rutas y una decisión de riesgo. |
| [M06 · Supervivencia y medicina](M06.md) | 20–24 | Media | Sangrar, tratarse, buscar agua y reconocer una enfermedad cambia el viaje. |
| [M07 · Combate y paisaje sonoro](M07.md) | 25–29 | Alta | La postura, el arma y el ruido cambian un duelo a pie. |
| [M08 · Infectados y hordas](M08.md) | 30–32 | Alta | Disparar cerca del pueblo puede convertir una ventaja en una retirada. |
| [M09 · Vida en el campo](M09.md) | 33–36 | Alta | El clima, la fabricación y la caza permiten sobrevivir lejos de las casas. |
| [M10 · Mapa compartido y expansión](M10.md) | 37–39 | Alta | Toda la población comparte un valle más grande y navegable. |
| [M11 · Grupos y comunicación](M11.md) | 40–42 | Media | Se puede cooperar, conversar y cortar el contacto indeseado. |
| [M12 · Beta cerrada de Survival en PC](M12.md) | 43–46 | Alta | Un grupo externo puede completar una sesión y recuperar su mundo en una red de confianza. |
| [M13 · Battle Royale](M13.md) | 47–50 | Alta | El mismo servidor dedicado, en modo de rondas, completa dos ciclos sin tocar Survival. |
| [M14 · Cliente Android](M14.md) | 51–54 | Alta | Dos dispositivos físicos y un PC comparten reglas y partida en ambos modos. |
| [M15 · Internet, operación y voz](M15.md) | 55–58 | Muy alta | Una prueba controlada valida sesiones, límites y voz opcional. |
| [M16 · Construcción y refugios](M16.md) | 59–61 | Muy alta | Es posible construir y perder un refugio sin bloquear el valle. |
| [M17 · Vehículos terrestres](M17.md) | 62–65 | Muy alta | Un grupo repara un vehículo, lo conduce y sale sin perder su carga. |
| [M18 · Ríos, lanchas y validación final](M18.md) | 66–68 | Muy alta | Una travesía enlaza orillas, vehículos y supervivencia en el mismo mundo. |

## Hitos comprobables

| Cierre | Qué se puede evaluar con evidencia |
| --- | --- |
| ZC-11 | Tomar, llevar, repartir y soltar con dos clientes sin duplicar. |
| ZC-19 | Primera expedición que permite juzgar estilo, saqueo, peligro y pérdida real. |
| ZC-32 | Duelo a pie con heridas y retirada ante una horda atraída por el ruido. |
| ZC-46 | Decisión de beta cerrada de Survival en PC sobre red de confianza. |
| ZC-50 | Dos rondas completas de Battle Royale sin alterar el valle persistente. |
| ZC-54 | Beta cruzada en PC y Android en red de confianza. |
| ZC-58 | Evaluación de operación y voz en entorno controlado. Aún requiere decisión de despliegue. |
| ZC-68 | Prueba integral de construcción, transporte y agua. No autoriza publicación. |

## Cola

Esta tabla en `main` es la única fuente del orden y el estado. Las fichas describen objetivos. Los issues coordinan quién hace la tarea. Los enlaces de cierre remiten a actas revisadas. Un módulo acaba al cerrar su última fila. Dificultad, reparto de hitos y parámetros de balance son propuestas iniciales, sujetos al [procedimiento de cambio](../../CONTRIBUTING.md).

| ID y contrato | Módulo | Entrega | Estado | Evidencia |
| --- | --- | --- | --- | --- |
| [ZC-01](M01.md#zc-01) | M01 | Una elección común para la señal y la recogida | CERRADO | [Acta](actas/ZC-01.md) |
| [ZC-02](M01.md#zc-02) | M01 | Catálogo único de tipos | CERRADO | [Acta](actas/ZC-02.md) |
| [ZC-03](M01.md#zc-03) | M01 | Objetos apoyados en el escenario | CERRADO | [Acta](actas/ZC-03.md) |
| [ZC-04](M02.md#zc-04) | M02 | Versión de sesión y datos privados | CERRADO | [Acta](actas/ZC-04.md) |
| [ZC-05](M02.md#zc-05) | M02 | Identidad del ejemplar y su origen | CERRADO | [Acta](actas/ZC-05.md) |
| [ZC-06](M02.md#zc-06) | M02 | Recogida dirigida y única bajo disputa | CERRADO | [Acta](actas/ZC-06.md) |
| [ZC-07](M02.md#zc-07) | M02 | Guardado consistente y recuperación | CERRADO | [Acta](actas/ZC-07.md) |
| [ZC-08](M03.md#zc-08) | M03 | Bolsa, pilas y carga | CERRADO | [Acta](actas/ZC-08.md) |
| [ZC-09](M03.md#zc-09) | M03 | Panel de inventario jugable | LISTO | — |
| [ZC-10](M03.md#zc-10) | M03 | Mover, dividir, combinar y soltar | PENDIENTE | — |
| [ZC-11](M03.md#zc-11) | M03 | Manos, accesos y fatiga | PENDIENTE | — |
| [ZC-12](M04.md#zc-12) | M04 | Nacimiento y reaparición seguros | PENDIENTE | — |
| [ZC-13](M04.md#zc-13) | M04 | Cadáver registrable y pérdida de equipo | PENDIENTE | — |
| [ZC-14](M04.md#zc-14) | M04 | Desconexión en peligro y regreso | PENDIENTE | — |
| [ZC-15](M04.md#zc-15) | M04 | Apariencia, prendas y capacidad | PENDIENTE | — |
| [ZC-16](M05.md#zc-16) | M05 | Dos caminos de Paso Norte a La Clínica | PENDIENTE | — |
| [ZC-17](M05.md#zc-17) | M05 | Puertas, interiores y visibilidad | PENDIENTE | — |
| [ZC-18](M05.md#zc-18) | M05 | Botín contextual y reposición | PENDIENTE | — |
| [ZC-19](M05.md#zc-19) | M05 | Prueba de la primera expedición | PENDIENTE | — |
| [ZC-20](M06.md#zc-20) | M06 | Acciones que consumen tiempo | PENDIENTE | — |
| [ZC-21](M06.md#zc-21) | M06 | Heridas, sangre y vendajes | PENDIENTE | — |
| [ZC-22](M06.md#zc-22) | M06 | Agua, comida y conservación | PENDIENTE | — |
| [ZC-23](M06.md#zc-23) | M06 | Enfermedades reconocibles | PENDIENTE | — |
| [ZC-24](M06.md#zc-24) | M06 | Inconsciencia y rescate | PENDIENTE | — |
| [ZC-25](M07.md#zc-25) | M07 | Postura, apuntado y cobertura | PENDIENTE | — |
| [ZC-26](M07.md#zc-26) | M07 | Combate cuerpo a cuerpo | PENDIENTE | — |
| [ZC-27](M07.md#zc-27) | M07 | Familias de armas y munición real | PENDIENTE | — |
| [ZC-28](M07.md#zc-28) | M07 | Retroceso, recuperación e impactos | PENDIENTE | — |
| [ZC-29](M07.md#zc-29) | M07 | Mezcla espacial y señales del duelo | PENDIENTE | — |
| [ZC-30](M08.md#zc-30) | M08 | Percepción y búsqueda de los Z | PENDIENTE | — |
| [ZC-31](M08.md#zc-31) | M08 | Población, rutas y reaparición | PENDIENTE | — |
| [ZC-32](M08.md#zc-32) | M08 | Hordas atraídas por ruido | PENDIENTE | — |
| [ZC-33](M09.md#zc-33) | M09 | Hora, lluvia y exposición | PENDIENTE | — |
| [ZC-34](M09.md#zc-34) | M09 | Fabricación y reparación | PENDIENTE | — |
| [ZC-35](M09.md#zc-35) | M09 | Fuego, agua tratada y cocina | PENDIENTE | — |
| [ZC-36](M09.md#zc-36) | M09 | Fauna y aprovechamiento | PENDIENTE | — |
| [ZC-37](M10.md#zc-37) | M10 | Sectores y visibilidad de red | PENDIENTE | — |
| [ZC-38](M10.md#zc-38) | M10 | Siete lugares con identidad propia | PENDIENTE | — |
| [ZC-39](M10.md#zc-39) | M10 | Expansión del valle y orientación | PENDIENTE | — |
| [ZC-40](M11.md#zc-40) | M11 | Grupo e invitaciones | PENDIENTE | — |
| [ZC-41](M11.md#zc-41) | M11 | Chat local y de grupo | PENDIENTE | — |
| [ZC-42](M11.md#zc-42) | M11 | Silencio, bloqueo y moderación | PENDIENTE | — |
| [ZC-43](M12.md#zc-43) | M12 | Primera partida y opciones accesibles | PENDIENTE | — |
| [ZC-44](M12.md#zc-44) | M12 | Presupuesto del cliente y del servidor | PENDIENTE | — |
| [ZC-45](M12.md#zc-45) | M12 | Instalación, actualización y recuperación | PENDIENTE | — |
| [ZC-46](M12.md#zc-46) | M12 | Decisión de beta cerrada de Survival | PENDIENTE | — |
| [ZC-47](M13.md#zc-47) | M13 | Lobby central de 120 segundos | PENDIENTE | — |
| [ZC-48](M13.md#zc-48) | M13 | Despliegue y eliminación | PENDIENTE | — |
| [ZC-49](M13.md#zc-49) | M13 | Círculo, fases y daño exterior | PENDIENTE | — |
| [ZC-50](M13.md#zc-50) | M13 | Ganador y retorno automático | PENDIENTE | — |
| [ZC-51](M14.md#zc-51) | M14 | Instalación de prueba en Android | PENDIENTE | — |
| [ZC-52](M14.md#zc-52) | M14 | Controles completos y multitáctiles | PENDIENTE | — |
| [ZC-53](M14.md#zc-53) | M14 | Suspensión, consumo y perfiles móviles | PENDIENTE | — |
| [ZC-54](M14.md#zc-54) | M14 | Beta cruzada PC y Android | PENDIENTE | — |
| [ZC-55](M15.md#zc-55) | M15 | Sesiones y transporte para entornos no confiables | PENDIENTE | — |
| [ZC-56](M15.md#zc-56) | M15 | Operación del servidor dedicado | PENDIENTE | — |
| [ZC-57](M15.md#zc-57) | M15 | Voz opcional por proximidad y grupo | PENDIENTE | — |
| [ZC-58](M15.md#zc-58) | M15 | Prueba de servicio bajo condiciones adversas | PENDIENTE | — |
| [ZC-59](M16.md#zc-59) | M16 | Colocación y coste de una pieza | PENDIENTE | — |
| [ZC-60](M16.md#zc-60) | M16 | Refugio, acceso y almacenamiento | PENDIENTE | — |
| [ZC-61](M16.md#zc-61) | M16 | Mantenimiento, incursión y ruina | PENDIENTE | — |
| [ZC-62](M17.md#zc-62) | M17 | Vehículo recuperable | PENDIENTE | — |
| [ZC-63](M17.md#zc-63) | M17 | Conducción y ocupantes | PENDIENTE | — |
| [ZC-64](M17.md#zc-64) | M17 | Colisión, avería y rescate | PENDIENTE | — |
| [ZC-65](M17.md#zc-65) | M17 | Viaje persistente entre sectores | PENDIENTE | — |
| [ZC-66](M18.md#zc-66) | M18 | Orillas, vadeo y natación | PENDIENTE | — |
| [ZC-67](M18.md#zc-67) | M18 | Lancha, atraque y carga | PENDIENTE | — |
| [ZC-68](M18.md#zc-68) | M18 | Campaña de integración y cierre | PENDIENTE | — |
