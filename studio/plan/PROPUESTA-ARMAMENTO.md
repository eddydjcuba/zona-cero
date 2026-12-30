# Armamento de Bahía del Vigía

Propuesta de diseño solicitada por dirección. Revisión de la rama de Bahía en `9a7f0c2` y del inventario local en curso. La autorización para activar cada función pertenece a la [cola](PLAN.md#cola). Mantener la excepción de PC local y ZC-03 abiertos. Los valores de esta ficha son objetivos de ensayo en el juego, pendientes de validación.

## La decisión antes del combate

En Puerto Viejo se puede conservar munición y exponerse a un golpe, usar una pistola y abandonar el lugar antes de que lleguen infectados, o dejar pasar al rival. En una calle abierta, correr reduce el tiempo de exposición pero empeora el siguiente disparo. Dentro de una casa, una herramienta larga puede golpear el marco. El color del botín indica su procedencia y frecuencia. Un objeto de nivel alto puede ser un mal intercambio por espacio, ruido o tiempo de recuperación.

## Orden de habilitación

1. Conservar [ZC-05](M02.md#zc-05) como requisito de identidad única. Un arma, sus piezas y cada cargador necesitan propietario, ubicación y estado. La vista local admite por ahora una pila por tipo. Antes de admitir dos armas iguales, probar la identidad de cada ejemplar en contenedor, mochila, suelo, manos y cadáver.
2. Tras cerrar ZC-24, [ZC-25](M07.md#zc-25) debe validar cobertura y postura en Bahía. Comparar el mismo ángulo desde una puerta y tras una valla. Un objetivo en zona ciega no produce marca, nombre, resaltado ni ayuda de puntería. Si el jugador dispara hacia el ruido, la primera superficie sólida detiene el disparo.
3. ZC-26 empieza con puños y bate en una escena de pruebas. Incorporar las demás herramientas solo después de demostrar el ciclo completo contra un jugador y un infectado.
4. ZC-27 separa las familias de munición para las tres armas existentes. La primera pieza desmontable será `dot_s`. Validar desmontaje con mochila llena antes de extender a las demás.
5. ZC-28 comprueba retroceso y protección. Comparar primero `hunter` con `rifle`. Después evaluar `smg` y por último `precision`. Cada variante requiere modelo con licencia, agarre, animaciones, señales sonoras, icono, definición y prueba de compatibilidad antes de aparecer en cajas.
6. ZC-29 valida mezcla y respuesta al ruido. Publicar resultados y exigir revisión integrada del módulo antes de avanzar. Repetir en servidor y móvil cuando sus contratos lo habiliten.

## Golpes y herramientas

Valores propuestos en metros, grados totales de arco, puntos de salud y aguante. Los tres tiempos son segundos de preparación, contacto y recuperación. El coste se descuenta una vez al iniciar, incluso si el golpe falla. El alcance se mide desde el centro del atacante hasta la superficie del blanco.

| Acción o ID | Alcance | Arco | Daño | Coste | Tiempos | Gesto y uso |
|---|---:|---:|---:|---:|---|---|
| Puños, manos vacías | 0,95 | 65 | 8 | 6 | 0,18 / 0,11 / 0,35 | Alternar brazos, salida de emergencia |
| `knife` | 1,05 | 45 | 16 | 8 | 0,19 / 0,10 / 0,43 | Movimiento corto con una mano |
| `bat` | 1,65 | 90 | 22 | 14 | 0,34 / 0,14 / 0,63 | Barrido amplio |
| `crowbar` | 1,40 | 70 | 20 | 13 | 0,31 / 0,13 / 0,57 | Golpe diagonal, herramienta reutilizable |
| `hammer` | 1,10 | 50 | 19 | 11 | 0,28 / 0,11 / 0,52 | Golpe corto, útil en puertas |
| `machete` | 1,45 | 75 | 24 | 13 | 0,30 / 0,12 / 0,59 | Corte lateral |
| `axe` | 1,55 | 55 | 32 | 20 | 0,48 / 0,14 / 0,82 | Descenso a dos manos |
| `shovel` | 1,80 | 55 | 23 | 17 | 0,40 / 0,15 / 0,77 | Empuje con el extremo |
| `sledge` | 1,75 | 60 | 40 | 28 | 0,68 / 0,17 / 1,10 | Carga visible de hombros, recuperación larga |

El ataque fija dirección al completar el 70 % de la preparación. Durante el contacto se comprueban el arco barrido, la distancia y el primer obstáculo en cada paso de simulación. Solo recibe daño el primer blanco válido. Repetir un mensaje o solapar varios huesos nunca multiplica el golpe. Morir, caer inconsciente o perder el objeto cancela el contacto pendiente. Una orden de cambio durante la recuperación espera al final. Exigir soltar antes de iniciar el siguiente ataque.

Mantener guardia consume 4 puntos de aguante por segundo. Un golpe dentro de los 100° frontales consume 12 adicionales y reduce el daño al 40 %. Sin aguante suficiente la guardia cae durante 0,55 s y entra el daño entero. La guardia sirve frente a golpes directos. Proyectiles, ácido y embestidas la ignoran. La sierra y los útiles de reparación conservan sus acciones de oficio. Demoler estructuras exige permiso y reglas de M16.

## Armas a distancia

La referencia ejecutable está en [el catálogo](../../item_catalog.gd) y [la simulación](../../sim.gd). Para las tres primeras se conserva el daño, alcance, intervalo y duración de recarga de la alfa como grupo de control. La escopeta actual admite seis cartuchos. La propuesta conserva un cartucho en recámara y adopta el tubo de cinco del [contrato de Bahía](BAHIA-SURVIVAL.md). Las restantes cifras son hipótesis de balance.

| ID y uso | Daño base | Alcance m | Intervalo s | Recarga s | Caja → unidad | Alimentación | Accesorios permitidos |
|---|---:|---:|---:|---:|---|---|---|
| `pistol` respaldo | 26 | 25 | 0,29 | 1,35 | `box9` ×20 → `round9` | `mag12` | `light_s`, `dot_s` |
| `shotgun` interior | 72 máx. | 13 | 0,76 | 2,20 por tubo | `box12` ×10 → `round12` | Tubo 5 + recámara 1 | `light_l`, `saddle` |
| `rifle` versátil | 22 | 36 | 0,10 | 1,90 | `box556` ×30 → `round556` | `mag30` | `dot` o `scope4`, `grip`, `light_l` |
| `hunter` cazador | 56 | 44 | 1,05 | 3,00 completa | `box308` ×10 → `round308` | Interno 5 | `scope4`, `sling` |
| `smg` movilidad | 16 | 21 | 0,08 | 1,60 | `box9` ×20 → `round9` | `mag25` | `dot`, `stock`, `light_l` |
| `precision` posición fija | 68 | 55 | 1,55 | 2,70 | `box308` ×10 → `round308` | `mag10` | `scope4` o `scope8`, `bipod`, `sling` |

Respetar las huellas, masas y niveles del [catálogo propuesto](CATALOGO-LOOT.csv). En la cámara actual la visibilidad termina a 27 m. Para los ensayos de distancias superiores utilizar blancos fijos y medir la traza. Posponer la aparición de las armas de largo alcance hasta que el encuadre al apuntar permita distinguir sus usos sin revelar objetivos detrás de muros. Un zoom libre nunca extiende la información autorizada.

Una pieza por ranura. Las miras reducen el movimiento visual del punto de apuntado y las ópticas estrechan el campo durante el uso. `stock` y `grip` reducen un 10 % el aumento de dispersión. `bipod` lo reduce un 20 % solo tumbado e inmóvil. `sling` reduce en 0,12 s el cambio desde el hombro. `saddle` guarda hasta cuatro cartuchos identificados fuera del tubo. Ambas linternas consumen carga, revelan posición y respetan paredes. Montar tarda 1,2 s. Un intercambio sin hueco válido se rechaza antes de mover piezas. Una pieza incompatible muestra su familia aceptada.

## Inventario, acción y representación

- **PC.** Tab para inventario, arrastrar a manos, funda u hombro y usar 1–0 para accesos. Botón secundario mantiene apuntado o guardia, primario inicia el ataque. Solo `smg` y `rifle` repiten al mantener. R recarga fuera del inventario y gira durante el arrastre. Al abrir el panel, perder foco o morir se liberan botones y se exige una pulsación nueva.
- **Móvil.** Proponer zona de giro, botón de ataque, guardia o apuntado y recarga separados. Soltar el dedo, cancelar el gesto o abrir el panel termina el ataque sostenido. Usar las mismas ventanas de simulación y restricciones de visibilidad.
- **Animación.** Validar descanso, desenfunde, giro, preparación, contacto, fallo, bloqueo, recuperación, recarga parcial y vacía, interrupción y guardado en cada cuerpo. Separar torso y locomoción con el rig existente. Marcar en vídeo la señal de impacto de la simulación. Una animación repetida no aplica daño. Para vendarse, retirar el arma de las manos.
- **Conservación.** La caja se consume al abrir si caben sus unidades. R escoge el cargador compatible más lleno, con desempate por ID estable. En el 60 % de la recarga se intercambia el cargador de una vez. Antes de ese punto una cancelación deja el anterior, después queda el nuevo. Para depósitos internos transferir una unidad cada 0,44 s o 0,60 s respectivamente. Una cancelación conserva las unidades ya introducidas.
- **Migración.** Mantener los cartuchos heredados en su familia según el arma dueña. Con seis cartuchos heredados de escopeta, asignar cinco al tubo y uno a recámara. Con uno a cinco, asignar uno a recámara y el resto al tubo. Conservar vacía el arma descargada. Aplicar la migración solo tras aprobación y conservar el formato antiguo hasta entonces. Conservar cada `ammo` antigua como un vale de una sola elección de caja, registrar su consumo una vez y excluirlo de generación nueva. Revisar el total antes y después. Si falta espacio o falla el guardado, conservar el estado anterior íntegro.
- **Desgaste.** Ensayar 100 puntos iniciales, pérdida de 0,1 por disparo y 0,25 por contacto de herramienta. Avisar a 20. A cero se bloquea la acción, sin consumir munición. `cleaning` recupera 25 puntos hasta el máximo durante 4 s de manos ocupadas. Consumir el uso solo al completar. Los valores requieren medir el tiempo de juego entre mantenimientos.

## Impacto y pruebas obligatorias

El dueño de la simulación resuelve acción, alcance, postura, cobertura, protección equipada y una única entrega al sistema de salud con ID, blanco, zona, potencia y categoría. El sistema de salud aplica la reducción y decide consecuencias. Conservar como referencia la escopeta actual con daño redondeado de 72 menos 3 por metro y un solo resultado. No sumar de nuevo el daño si se representan varios impactos visuales.

Para ZC-28 ensayar una desviación inicial de 0,4° en reposo, incremento por disparo de 0,5° hasta 4° y recuperación de 3° por segundo tras 0,15 s sin disparar. Comparar multiplicadores de 1,6 al caminar, 0,8 agachado y 0,65 tumbado inmóvil. Bloquear disparo en sprint. Usar una semilla registrada por serie. Separar sacudida visual opcional de esta desviación.

| Ensayo | Condición para aprobar |
|---|---|
| Cobertura y golpes | Repetir a 15, 30 y 60 FPS. Frente, espalda, puerta cerrada, blanco fuera del arco y segundo mensaje del mismo golpe dan el resultado esperado, idéntico en ambas vistas. |
| Cargadores | Probar cada arma con las cuatro familias y los cuatro cargadores. Rechazar combinaciones fuera de tabla. Cancelar justo antes y después de cada transferencia, morir y reconectar. Cinco cartuchos iniciales menos uno disparado dejan cuatro. |
| PvP | 30 series por arma en reposo, marcha y postura baja. Medir dispersión, tiempo hasta el primer impacto y daño total. La cámara y el nivel gráfico no alteran esos resultados. |
| Infectados y ruido | Un único evento de disparo alimenta efectos, audio y alerta. Comparar con los 38 m de convocatoria actuales en Bahía. Un golpe ordinario se ensaya a 5 m y uno pesado a 9 m. Evitar dobles alertas al retransmitir. |
| Sonido y accesibilidad | Separar fallo, bloqueo, acierto, vacío, recarga y disparo. Acertar lado y amenaza en 8 de 10 ensayos sin mirar. Repetir con pared, volumen cero y sacudida desactivada. |

Registrar revisión, semilla, frecuencia, distancia, postura, ID de acción y resultado en las evidencias exigidas por [M07](M07.md). Las pruebas actuales de simulación, posturas, inventario, visión y audio solo sirven de referencia hasta añadir estos casos.

## Referencias técnicas

Godot 4.6 documenta [consultas físicas de rayos y formas](https://docs.godotengine.org/en/4.6/classes/class_physicsdirectspacestate3d.html) y [mezcla por pistas y acciones interrumpibles](https://docs.godotengine.org/en/4.6/tutorials/animation/animation_tree.html). Para el prototipo se propone comparar esas opciones con las trazas de [Bahía](../../bahia/survival_local.gd) y las poses de [Superviviente](../../survivor.gd), sin sustituir el flujo existente antes de medirlo.
