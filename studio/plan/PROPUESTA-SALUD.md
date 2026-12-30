# Salud y rescate en Bahía del Vigía

Propuesta de diseño para Survival. Parámetros ficticios de juego, sujetos a pruebas. Referencia de partida en `9a7f0c2`, Godot 4.6.3. La cola, las fichas de [M04](M04.md), [M06](M06.md) y [M07](M07.md) y las [pruebas de cierre](PRUEBAS.md) conservan su vigencia. Este documento no habilita desarrollo ni modifica Battle Royale.

**Decisión del jugador.** Tras recibir un disparo, puedo cruzar a cubierto antes de vendarme, pedir ayuda a alguien que oye a los infectados o retirarme con una herida abierta. La gravedad, el tiempo y los objetos disponibles deben explicar el resultado.

En la alfa actual `sim.gd` descuenta vida, hambre y sed. `item_catalog.gd` otorga 45 de vida al usar `med`. Bahía ya representa el vendaje, las gotas y la cojera. Al habilitar cada ficha, migrar una regla por vez. No aplicar la curación instantánea junto con la nueva ni inferir heridas de una animación.

## Estado de una vida

| Dato privado | Escala y límites | Uso |
|---|---|---|
| Vida V | 0–100, inicio 100 | A cero termina la vida. El daño directo puede ser letal sin rescate. |
| Sangre B | 0–100, inicio 100 | A 45 o menos baja un 20 % la recuperación de aguante. A 20 o menos hay colapso. A cero hay muerte. |
| Impacto I | 0–100, inicio 0 | A 100 provoca colapso. Desciende 8 puntos/s después de 4 s sin golpe. |
| Hidratación H y energía E | 0–100, inicio 80 | Advertencia al llegar a 30, carencia a 10, daño al agotarse. |
| Heridas | Hasta tres abiertas | Cada una guarda ID, zona, autor, momento, intensidad, suciedad y reserva de tratamiento. |
| Afecciones | Dos independientes | Una progresión por tipo, con fase, exposición, próximo cambio y alivio pendiente. |
| Estado | Consciente, incapacitado, muerto | Un único estado por `life_id`. El servidor publica solo los indicios observables a testigos autorizados. |

Calcular en milésimas de punto con resto acumulado por intervalo. El reloj de la simulación determina los tiempos. Rechazar valores no finitos, negativos, zonas desconocidas, acciones caducadas y eventos repetidos antes de mutar. Saturar cada depósito tras aplicar el cambio. Si se retrasa un paso, dividir en los instantes de cambio de fase, vencimiento o cruce de umbral.

## Resolución de daño

1. Verificar vida, protección de aparición, alcance, colisión y autoridad del evento. Un ataque o disparo afecta una vez por objetivo y ejecución. Agrupar los perdigones antes de resolver protección, impacto y herida. El contacto de un charco y cada pulso tienen índices distintos.
2. Hasta ZC-28 usar multiplicador 1 y la protección actual. Al habilitar zonas, proponer cabeza 1,45, tronco 1, brazos 0,75 y piernas 0,85. Tomar la primera zona válida de la traza de servidor. Daño bruto D igual al daño base por multiplicador, redondeado al entero más cercano y limitado a 150. En escopeta el conjunto de perdigones no supera el daño base de un disparo antes de aplicar zona.
3. Para impacto físico en tronco, el chaleco equipado absorbe el mínimo entre durabilidad y la parte entera de 0,55 × D. Restar esa cantidad de la prenda. Usar una sola protección por zona. En otras zonas la absorción inicial es cero. El objeto en la mochila carece de efecto. Las pérdidas por sed, sangre o contaminación omiten armadura.
4. Restar el daño neto N a V. Si N es positivo, sumar a I el menor de 70 y 1,5 × N + 0,4 × absorción. Un impacto contundente añade 10 dentro de ese mismo tope. Si la víctima sigue viva, resolver la herida y después el colapso. Los pulsos de ambiente no acumulan impacto.

Ejemplo con daño de pistola 26 al tronco y chaleco con 30 puntos. Absorbe 14, conserva 16, resta 12 de vida y agrega 23,6 de impacto. Con 4 de durabilidad absorbe 4, se agota y resta 22 de vida. Un valor de entrada cero no produce desgaste, ruido de dolor ni herida.

| Fuente | Efecto secundario propuesto |
|---|---|
| Bala, corte, mordida o garra | Con N de 8–15 abre una herida leve, 16–29 media, 30 o más grave. Mordidas y garras dejan marca sucia. |
| Golpe, mazazo, salto y embestida | Impacto contundente. Un golpe de al menos 18 en pierna provoca cojera 40 s. Repetir renueva hasta 40 s. |
| Escupitajo y charco del Salobre | Conservar daño y cadencia del ataque de Bahía. El contacto ensucia como máximo una herida abierta por charco. Sin herida no genera afección. |
| Grito del Vocero | Alerta a la horda. Daño, heridas e impacto nulos. |
| Caída, vehículo, clima, fauna futura | Conectar cuando existan sus fuentes autorizadas. Evitar inventar daño por altura de cámara, desnivel visual o contacto pintado. |

## ZC-20 y ZC-21 · Tiempo de acción y hemorragia

Reservar una unidad real y el objetivo por ID de acción. Guardar el arma en una ubicación válida antes de iniciar. Si falta hueco, explicar qué liberar. Mantener las manos ocupadas. Para ayudar, exigir consentimiento, hasta 1,6 m y línea directa durante toda la acción. Si el aliado está incapacitado, respetar su permiso de rescate configurado antes de caer, con ayuda de grupo como opción inicial. La reserva más antigua gana y el ID de actor desempata.

En cada paso resolver primero daño y pérdidas vencidas, muerte, incapacidad y vencimiento de rescate. Después comprobar cancelación, distancia, muro, retirada de permiso y existencia del material. Finalmente confirmar una vez, descontar el objeto y emitir el resultado. Si hay carrera, disparo, cambio de objeto, golpe directo, desconexión o cancelación explícita antes de confirmar, liberar reservas. La pérdida periódica de sangre no interrumpe el vendaje. Cerrar el panel después de confirmar no revierte el gasto.

| Herida | Pérdida de B por segundo | Tras 30 s | Tras 60 s |
|---|---:|---:|---:|
| Leve | 0,15 | 4,5 | 9 |
| Media | 0,35 | 10,5 | 21 |
| Grave | 0,65 | 19,5 | 39 |

Sumar hasta 1,50/s. Con tres heridas, una nueva solo reemplaza la de menor intensidad si es más grave y conserva la causa que corresponda. Cancelar su reserva si cambia el ID. Dos medias desde B 100 dejan 79 tras 30 s. Si se cierra una en ese instante, a los 60 s quedan 68,5. Sin heridas, tras 30 s a salvo con H y E por encima de 30, recuperar 0,18 B/s y 0,06 V/s. La recuperación se detiene al volver al combate.

| Objeto propuesto | Tiempo | Resultado del juego |
|---|---:|---|
| `bandage` o `gauze` | 4 s o 6 s | Cierra una herida elegida, por defecto la más intensa y antigua. No aumenta V. |
| `med` | 6 s | Con heridas cerradas aplica 1 V/s durante 20 s. El daño directo termina el beneficio. Sin acumulación. |
| `saline` | 7 s | Con heridas cerradas recupera 12 B con límite 100. No reinicia el contador de rescate. |
| `antiseptic` | 3 s | Elimina una marca sucia y frena nuevas exposiciones de esa herida. |
| `splint`, `analgesic` | 5 s, 2 s | El primero termina la cojera. El segundo reduce su penalización de velocidad de 20 % a 10 % durante 25 s. |
| `test_kit`, `antibiotic` | 3 s, 4 s | Revela la fase de una afección o adelanta la recuperación de la marca gris. No se requiere ninguna de las dos piezas para sobrevivir. |
| `trauma` | 4 s | Acelera el rescate estándar de 6 s. Mismos requisitos. |

Bloquear consumos sin efecto. Antes del primer sangrado garantizar vendas en La Clínica del mapa de control y en cajas sanitarias de nivel 1 en Bahía. Medir la ruta desde cada entrada costera. Permitir completar el primer auxilio sin acceder a territorio militar.

## ZC-22 y ZC-23 · Recursos y afecciones ficticias

Por segundo descontar 0,035 H y 0,022 E a pie. Multiplicar por 0,7 en reposo o 1,6 en carrera. Tras 600 s desde 80, a pie quedan 59 H y 66,8 E. Corriendo quedan 46,4 H y 58,88 E. Al agotarse H se pierden 0,35 V/s y al agotarse E se pierden 0,15 V/s. Tope conjunto de pérdidas ambientales de 0,5 V/s. La carencia reduce la recuperación de aguante un 25 %. Con sangre baja sumar penalizaciones hasta un máximo de 45 %.

Beber tarda 2 s y consume hasta 250 ml enteros a razón de 0,1 H/ml. Comer tarda 3 s y aporta 25 E por porción. Respetar capacidad, cantidad disponible y fecha de deterioro. Mezclar agua dudosa marca todo el destino. Mostrar la procedencia antes de beber. Guardar el vencimiento de la comida en tiempo del mundo. Una ración pasada pierde la mitad de su aporte y se identifica antes de usarla.

| Afección | Exposición e incubación | Síntoma y límite | Recuperación |
|---|---|---|---|
| Bruma de estuario | Cada ml dudoso suma un punto hasta 200. Al llegar a 200, incubar 90 s. | Icono de gota rayada, «Agua dudosa · Busca agua segura». Hasta 180 s con gasto adicional de 0,12 H/s. | Beber 250 ml seguros acumulados adelanta la recuperación. 60 s de recuperación con gasto extra a la mitad. |
| Marca gris | Una o varias heridas sucias suman en conjunto un punto/s hasta 45. Incubar 120 s. | Icono de venda moteada, «Herida sucia · Cierra la herida». Hasta 240 s con regeneración de vida detenida y 15 % menos de aguante recuperado. | Cerrar o limpiar todas las heridas y pasar 60 s sin otro golpe, o usar el objeto de alivio. Recuperación de 90 s sin penalización. |

Antes del umbral, tras 30 s sin exposición restar un punto/s hasta cero. Durante incubación, síntomas y recuperación, nuevas exposiciones del mismo tipo no reinician el contador. Después, limpiar carga y exigir una nueva exposición. Sin transmisión entre personas. Si coinciden ambas afecciones, aplicar una vez cada efecto y respetar el límite global de aguante. Guardar fase y tiempo restante, incluso a mitad de incubación.

## ZC-24 · Colapso, rescate y muerte

| Situación | Decisión del servidor |
|---|---|
| I alcanza 100 y B supera 20 | Incapacitar. Si sigue vivo, B supera 20, I baja a 35 o menos y nunca entró en plazo crítico durante esa caída, despertar sin ayuda. Un aliado puede anticiparlo con rescate. |
| B llega a 20 o menos | Incapacitar e iniciar un plazo único de 45 s. Si llega a cero antes, prevalece la muerte. No renovar por nuevos golpes ni al reconectar. |
| Rescate | Exigir V positiva, B superior a 20 y heridas cerradas. Tras 6 s de ayuda, fijar I en 25 y cancelar el plazo crítico. Para colapso por sangre, el aliado puede usar `saline` antes de comenzar. La regeneración pasiva también permite alcanzar el umbral. |
| V o B llegan a cero, o vence el plazo crítico | Resolver muerte una vez. El impacto letal prevalece sobre un rescate en ese mismo instante. |

Al caer se cancelan acciones y se bloquean desplazamiento, ataque, inventario y reaparición. Mostrar respiración, tiempo crítico y permiso de ayuda. Tras despertar, bloquear carrera 5 s sin invulnerabilidad. El rescate conserva equipo, heridas ya tratadas y valores restantes. No concede una vida adicional.

Registrar fuente terminal, responsable de la herida activa más intensa en una muerte por sangrado y desempate por la más antigua. Si la causa es agotamiento, conservar la causa ambiental. Una única baja por vida. Aplicar el contenedor de cadáver de ZC-13 y el cuerpo expuesto de ZC-14. Guardar heridas, fases, temporizadores, autor y reservas revocadas. Desconectar no limpia estados ni concede recompensas. Un reinicio restaura la última revisión confirmada sin volver a emitir consumos.

## Presentación y verificación

Reutilizar el HUD, gestos de `survivor.gd` y efectos de `sound.gd`. Mostrar primero causa mortal, luego herida y después necesidad. Usar forma, cantidad y texto junto al color. En PC elegir en inventario y mantener la acción contextual. En móvil mostrar botón grande equivalente con cancelación al soltar. El testigo observa postura y sonido localizado, nunca una silueta a través de un muro ni coordenadas del atacante oculto.

1. **ZC-20 · SIM, RED, VISTA.** Cancelar al inicio, en el paso anterior al final y después de confirmar. Repetir con dos clientes, pérdida de foco, objeto quitado y desconexión. Verificar cero o una unidad gastada.
2. **ZC-21 · SIM, RED, DATOS, VISTA.** Reproducir la tabla a 15, 30 y 60 Hz. Probar tres graves durante 10 s, pérdida 15. Probar cuarta herida, dos socorristas, muro y 1,59 frente a 1,61 m. Verificar el daño con chaleco puesto y guardado.
3. **ZC-22 · SIM, DATOS, VISTA.** Verter 300 ml con 100 ml libres, conservar 200 ml. Repetir las dos rutas y reiniciar antes del deterioro. Comparar indicadores y estado del servidor.
4. **ZC-23 · SIM, DATOS, VISTA.** Semilla 1407. Comparar agua segura, 199 ml dudosos y 200 ml. Guardar a 89 s de incubación y verificar el siguiente segundo. Repetir con dos heridas sucias. El control sano queda sin síntomas.
5. **ZC-24 · SIM, RED, DATOS, MOV.** A B 19 con una herida media, cerrar en 4 s, recuperar 12 B en 7 s y rescatar en 6 s. Resultado esperado B 29,6 a los 17 s. Probar también B cero, plazo vencido, ayuda duplicada, impacto final, reconexión y cadáver único. Rechazar valores extremos y mensajes de una vida anterior.

Registrar tiempos, entradas, cantidades, ID de vida, transición y causa. Estas son metas de prueba. El cierre requiere las evidencias integradas de cada ficha en orden.
