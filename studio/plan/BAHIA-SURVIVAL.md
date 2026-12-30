# Bahía del Vigía · personajes, criaturas y cajas

Propuesta de dirección para Survival. Los jugadores usan cuatro bases adultas. Bahía local sustituye los bots humanos por zombis clásicos y mutantes. Mantiene los suministros sueltos. Este documento define la siguiente producción. Los valores de equilibrio son iniciales. No cierra tareas de la [cola](PLAN.md).

## 1 · Jugadores

Conservar los identificadores Bruno, Inés, Darío y Vera y sustituir sus apariencias una por una. Empezar por Bruno. Exigir mallas humanas adultas con anatomía natural, base modular con ropa interior, pelo separado, manos articuladas y piel con albedo, normales y rugosidad. Cuatro siluetas reconocibles sin cambiar las cajas de impacto. Revisar en Blender la escala en metros, el apoyo de los pies y el eje del arma. Una ficha por modelo y animación con autor, enlace, licencia de redistribución en el repositorio y hash. Descartar descargas sin derechos verificables.

| Grupo | Clips y mezclas | Criterio visible |
| --- | --- | --- |
| Movimiento | Reposo, respiración cansada, caminar y correr en ocho direcciones, sprint frontal, arranque, parada y giros de 90 y 180 grados | Pie plantado con deriva menor de 3 cm. Sonido al apoyar cada pie |
| Postura | Agacharse, avanzar agachado, levantarse, tumbarse, reptar, incorporarse y cojear | Pelvis estable, rodillas sin inversión. Activar solo estados admitidos por la simulación |
| Armas | Manos libres, pistola, arma larga y escopeta. Equipar, bajar, apuntar, disparar, cargar con y sin munición restante, accionar cerrojo y guardar | Ajustar agarre por arma y mezclar torso con piernas. Interrumpir al morir sin duplicar munición |
| Contacto | Guardia, ataque corto, fuerte, empujón, bloqueo y reacción frontal, lateral y trasera | Un impacto por acción. La simulación decide daño y alcance |
| Vida | Abrir caja, recoger, comer, beber, vendar, cambiar prenda, recibir herida, caer inconsciente, despertar y morir | Cancelar al alejarse o interrumpir la acción sin consumir dos veces |

Revisar cada cuerpo de frente, perfil y espalda y en cámara isométrica a ambos extremos de zoom. Comprobar camiseta, abrigo, chaleco y mochila por separado y juntos. Conservar anclajes de ojos y manos para la futura primera persona. Probar Bajo y Ultra, 20 ciclos por acción, cambio de arma en movimiento y retorno al menú. Adjuntar vídeo antes de sustituir otra apariencia.

### Estado del primer pase en PC

- [Vídeo de movimiento](../../capturas/Civiles.mp4) y [elenco](../../capturas/Supervivientes.png). La elección de personaje es local. El esqueleto de 53 huesos usa las poses procedurales de Zona Cero y el clip de agachado. La simulación conserva el control del inventario y del daño.
- Los jugadores empiezan con ropa interior opaca integrada en la malla y pelo independiente. Chaqueta y vaqueros tienen geometría propia ajustada a cada cuerpo. El banco de pruebas usa `equip_fitted("upper")` y `equip_fitted("lower")`. Retirar una prenda devuelve el aspecto anterior. El inventario y las cajas de botín todavía no conceden estas prendas.
- Las pruebas de animación verifican el giro con pasos, la mirada y el parpadeo, las acciones con prendas y su retirada. La caída usa el esqueleto articulado y conserva la simulación de muerte vigente.
- En partida se ven desplazamiento, postura agachada, fatiga, reacción a heridas, caída, recogida, consumo, uso de botiquín, cambio de arma, fuego y recarga. El apuntado con botón derecho, el descanso del arma, el tiro tumbado y el arrastre con Z están disponibles en Bahía local. En Bahía local la postura define la altura de visión y tiro. El cuerpo tumbado ocupa una franja orientada con el jugador. Se comprueba el espacio para la maniobra antes de tumbarse, girar o avanzar. Se conserva el alcance de cada arma. Las poses de guardia, contacto, vendaje, apertura, cambio de prenda y pérdida de conciencia solo se muestrean en el banco de animaciones. No activan acciones nuevas en la simulación.
- Ejecutar `godot --headless --path . --script res://tests/civilians.gd` y `godot --path . --script res://tests/cast.gd`. Repetir las pruebas de marcha, detalle, agachado, gráficos y partida local antes de promover un cambio.
- Aprobación provisional de dirección sobre 8553b55, tras la revisión de las poses y 38 comprobaciones en Bahía. Se habilita la etapa 2 en Survival local para PC. Quedan pendientes de pulido los agarres, los recortes de ropa en primer plano y el realismo facial. ZC-03 sigue abierto y la etapa 3 queda pendiente.

## 2 · Zombis clásicos y fauna mutante

Cambio de dirección posterior a 7868826. Solo enemigos infectados en Survival local. Quedan aplazados los NPC humanos. Conservar 22 enemigos, diez zombis y doce mutantes. Los zombis no usan armas ni atacan a otros infectados.

Cada fila exige malla y locomoción propias, reposo, investigar ruido, perseguir, perder objetivo, atacar, fallar, recibir daño y morir. Los tiempos están en segundos para aviso, contacto y recuperación. Daño sobre 100 de salud antes de protección.

| Criatura y señal | Ataque | Tiempos | Alcance y efecto | Defensa |
| --- | --- | --- | --- | --- |
| Caminante, abre los brazos | Dentellada | 0,62 / 0,18 / 1,35 | 1,15 m, 13 | Retroceder |
| Corredor, adelanta el hombro | Arañazo | 0,32 / 0,15 / 1 | 1,45 m, 10 | Apartarse |
| Pesado, junta las manos | Mazazo | 1,05 / 0,23 / 2 | 1,65 m, 21 | Flanquear |
| Rastrero, cuadrúpedo que abre las fauces | Mordida | 0,4 / 0,15 / 1,1 | 1,3 m, 12 | Retroceder |
| Rastrero, se agazapa | Salto recto | 0,9 / 0,3 / 1,8 | 4 m, 18 | Paso lateral, choca con muros |
| Vocero, garganta hinchada | Grito | 1,3 / 0,5 / 3 | Alerta a vecinos a 65 m, sin daño, espera 25 s | Interrumpir antes del grito |
| Vocero, levanta el brazo | Zarpazo | 0,55 / 0,2 / 1,2 | 1,6 m, 14 | Bloquear |
| Coraza, hombro bajo | Embestida | 1,2 / 0,45 / 2,4 | 6 m, 28 | Esquivar, queda vulnerable tras chocar |
| Coraza, brazos arriba | Golpe frontal | 0,95 / 0,2 / 1,9 | Arco de 100°, 2 m, 22 | Flanquear |
| Salobre, levanta el hocico | Escupitajo | 1 / 0,2 / 2 | Hasta 9 m, 8 más 3 por segundo durante 3 s en el charco | Salir del área marcada |
| Salobre, cola tensa | Barrido | 0,7 / 0,25 / 1,6 | 1,8 m, 15 | Mantener distancia |

Fijar dirección al terminar el aviso. Cancelar el contacto si muere o queda aturdido. Ningún ataque atraviesa paredes. Verificar los once ataques con acierto, fallo, interrupción y dos objetivos. Las señales visuales deben entenderse sin sonido.

## 3 · Territorios y botín

| Territorio | Nivel | Población máxima por núcleo activo | Cajas por núcleo | Reposición mínima |
| --- | --- | --- | --- | --- |
| Puerto Viejo y Santa Bruma | T1 | 3 rastreros | 8 civiles | 15 min |
| Granjas y aldeas | T1 | 2 rastreros | 4 civiles y agrícolas | 15 min |
| Ciudad, Paso Norte y hospital | T2 | 5 rastreros y 1 vocero | 12 urbanas y sanitarias | 25 min |
| Cantera, astillero y muelles industriales | T2 | 3 salobres y 2 rastreros | 7 industriales | 25 min |
| Isla de Cuarentena | T3 | 4 salobres y 2 voceros | 6 sanitarias y tácticas | 40 min |
| Aeródromo, base y destacamentos 45–50 | T3 | 5 rastreros, 2 voceros y 1 coraza | 10 tácticas por base, 3 por destacamento | 40 min |
| Búnker | T4 | 2 corazas, 2 voceros y 4 rastreros | 4 reforzadas | 60 min |

Usar el perímetro real de las parcelas y calles de cada núcleo más 35 m. En solapamientos prevalece el recinto más específico. Excluir agua, puentes, interiores cerrados y 80 m alrededor de apariciones iniciales para crear criaturas. Activar a 220 m, dormir a 300 m sin combate. Nunca materializar a menos de 45 m o a la vista. Tras 12 s sin ver ni oír, investigar la última posición 20 s y regresar. Reponer tras 10 min sin observadores. Los gritos y tiros atraen población existente, sin generar refuerzos infinitos.

### Cajas como única fuente de botín generado

Elegir anclajes libres en porches, patios, almacenes y habitaciones. Solo aparece una caja física cerrada con símbolo de familia y número de nivel. No generar artículos sueltos ni obligar a registrar mobiliario. Mantener separados los objetos que abandona una persona y sus pertenencias al morir.

E a 1,8 m con visión directa abre dos paneles, caja y mochila. Mostrar peso, espacio, estado, calibre y compatibilidad. Transferir por unidad o pila. Esc, daño, muerte o alejarse cierran la interfaz. Una mochila llena deja el artículo en la caja. Dos personas pueden mirar, solo la primera transferencia válida recibe la unidad. Validar identificador, revisión, alcance y capacidad en la simulación autoritativa. Nunca confiar en el inventario enviado por un cliente.

Generar una vez por mundo, anclaje y ciclo. Guardar contenido restante y temporizador. Una caja abierta conserva sus restos hasta el fin del ciclo. Reponer solo tras el tiempo mínimo y 120 s sin personas a 100 m ni línea de visión. Reconectar o cerrar el panel no cambia la tirada. Variar anclaje dentro del mismo núcleo. Sin cajas superpuestas, flotantes o bloqueando puertas.

| Nivel | Pilas | Víveres | Medicina | Ropa y protección | Herramienta o melee | Munición | Arma de fuego | Accesorio |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T1 | 2–3 | 42 | 10 | 20 | 18 | 6 | 2 | 2 |
| T2 | 3–4 | 22 | 15 | 17 | 12 | 17 | 7 | 10 |
| T3 | 3–5 | 8 | 12 | 20 | 6 | 25 | 12 | 17 |
| T4 | 4–6 | 5 | 10 | 18 | 5 | 25 | 15 | 22 |

Pesos por pila sobre 100. Reservar una pila de víveres en cada caja civil T1 y una sanitaria en cada caja médica. Máximo un arma de fuego por caja. Si aparece un arma, reservar otra pila para munición compatible. Repetir categorías imposibles con los pesos restantes. Permitir artículos de niveles inferiores.

### Catálogo de lanzamiento propuesto

- T1 agua, refresco, fruta, conservas, galletas, vendas, gorra, camiseta, vaqueros, zapatillas, mochila escolar, linterna, cuchillo, bate y palanca.
- T2 cantimplora, suero, desinfectante, botiquín, chaqueta impermeable, botas, mochila de senderismo, chaleco civil, hacha, machete y martillo.
- T3 ración militar, uniforme, casco, guantes, botas de combate, chaleco táctico, placas, mochila militar y pala.
- T4 chaleco reforzado, visor nocturno, mochila de expedición y óptica de precisión.

| Arma | Desde | Caja de munición | Alimentación | Accesorios admitidos |
| --- | --- | --- | --- | --- |
| Pistola compacta | T1 | 9 mm × 20 | Cargador de 12 | Linterna corta, punto rojo compacto |
| Escopeta de corredera | T2 | Calibre 12 × 10 | Tubo de 5 | Linterna larga, banda portacartuchos |
| Rifle de caza | T2 | .308 × 10 | Interno de 5 | Mira 4×, correa |
| Subfusil | T3 | 9 mm × 20 | Cargador de 25 | Punto rojo, culata, linterna larga |
| Fusil de servicio | T3 | 5,56 × 30 | Cargador de 30 | Punto rojo o 4×, empuñadura, linterna larga |
| Fusil de precisión | T4 | .308 × 10 | Cargador de 10 | Mira 4× u 8×, bípode, correa |

Cada cargador extraíble tiene su propio identificador. Compartir calibre no permite intercambiar cargadores. Una sola pieza por ranura. Separar cajas de munición del contenedor de botín. Abrir un paquete conserva el total de cartuchos.

### Aceptación

Simular 10 000 cajas por nivel. Verificar límites, pesos antes de garantías, familias, compatibilidad y repetibilidad. Recorrer costa, ciudad, base y búnker en una misma sesión. Probar inventario lleno, recogida simultánea, desconexión y reinicio. Revisar 20 apariciones sin enemigos a menos de 80 m. Grabar una persecución con pérdida de visión y retorno al territorio. Repetir con servidor antes de declarar compatibilidad en red.

## Prioridad autorizada por dirección

En la fase 2 se incorpora por petición de dirección el inventario interactivo y la visión de `gameplay/inventario-movil` (0c2165c) en Bahía PC. Conservar los cuerpos y la simulación aprobados. Tab abre o cierra el inventario. El mundo sigue activo. E recoge y guarda automáticamente. Durante el arrastre, R o Espacio gira la pieza y Esc cancela el gesto. Sin gesto, Esc cierra el panel.

Arrastrar una pila dentro de la mochila de 8 × 6 o a Manos. La pistola admite funda, las armas largas admiten hombro y el chaleco protege solo en su ranura. En esta versión se admite un arma larga. Al equipar se intenta guardar lo anterior. Si la operación es incompatible o falta espacio, se conserva el estado anterior. El clic izquierdo usa el consumible en manos. El vendaje bloquea las transferencias. La carga reduce el máximo de resistencia en tres puntos por kilo hasta un mínimo de 25.

Arrastrar una pieza física a Cercanía deja una unidad en el mundo. Soltar en la barra 1–0 asigna una referencia. Arrastrar esa referencia a Cercanía quita el acceso sin tirar el objeto. La recogida exige hasta 2 m y paso libre. Las armas conservan cargador y reserva, los chalecos conservan desgaste. Los objetos soltados siguen la caducidad de la simulación local. Las cajas persistentes corresponden a la fase 3.

La visión utiliza 768 rayos en 27 m desde la altura de los ojos. Conservar las texturas del paisaje bajo la niebla gris azulada de 0c2165c. Ocultar enemigos y suministros sin línea visual de forma independiente al color. Comprobar paredes, esquinas, cambio de postura y retorno a partida. La máscara visual no autoriza impactos. Ejecutar además `tests/bahia_transfer.gd` y `tests/sight_test.gd`, este último también con ventana para comprobar píxeles.

Las hordas reúnen de 3 a 9 infectados existentes. Un disparo convoca hasta 38 m durante 10 s. El Vocero alcanza 65 m con línea de visión y convoca durante 14 s. Los miembros se dirigen a la última posición oída y buscan por los flancos. Al extinguirse la alerta se recupera la patrulla salvo contacto directo. No se generan enemigos por ruido. Salto, embestida, escupitajo, mazazo y golpe fijan dirección al 68 % del aviso. El audio espacial diferencia siete voces y once ejecuciones.

Repetir con Godot 4.6.3 mediante `--headless --path . --script res://tests/<nombre>.gd` para `fauna_combat_test`, `audio_test`, `inventory_bahia`, `sight_test`, `bahia_posturas`, `sim_test` y `net_test`. Para revisar el conjunto ejecutar `--windowed --path . --script res://tests/bahia_local.gd` sin quitar el foco a la ventana. Revisar las capturas y el registro de errores además del código de salida.

Desde c9aeb35 se aprueba una excepción para Survival local de PC antes del servidor y Battle Royale. El orden obligatorio es 1 jugadores, 2 zombis y mutantes, 3 territorios y cajas. Trabajar exclusivamente en la primera etapa pendiente. La aprobación requiere comprobar en partida y revisar evidencias antes de pasar a la siguiente. Se mantienen ZC-03 abierto y la cola general sin cierres implícitos.


## Diseños solicitados para la beta

La [auditoría de la beta](AUDITORIA-BETA.md) distingue la partida local del servidor. Las siguientes propuestas documentan dependencias sin abrir módulos ni cambiar su orden.

| Documento | Decisión que se probará |
|---|---|
| [Cajas por zona](PROPUESTA-LOOT.md) y [catálogo de 119 objetos](CATALOGO-LOOT.csv) | Qué ofrece cada nivel y cómo conservar unidades al recogerlas |
| [Salud y rescate](PROPUESTA-SALUD.md) | Cómo afectan los impactos, la protección y las afecciones a una vida |
| [Armamento](PROPUESTA-ARMAMENTO.md) | Cómo se equipan y resuelven los ataques de contacto y a distancia |
| [Construcción](PROPUESTA-CONSTRUCCION.md) | Dónde levantar una base y cómo asaltarla, mantenerla y repararla |
