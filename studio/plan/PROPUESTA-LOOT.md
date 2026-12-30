# Bahía del Vigía · Cajas y catálogo de Survival

Propuesta para revisión sobre 9a7f0c2, Godot 4.6.3. La dirección solicitó investigar en paralelo. Sigue abierta la fase de enemigos. Esta ficha conserva el orden de [Bahía](BAHIA-SURVIVAL.md), [la cola](PLAN.md) y [el inventario](M03.md). Ningún artículo nuevo queda habilitado en el juego por incluirlo aquí.

## Qué encuentra el jugador

En la costa se puede beber y vestirse. La ciudad facilita atención médica y armas de caza. En el astillero se buscan repuestos. La base favorece el combate y el búnker concentra equipo especializado. Una escopeta encontrada en una caja siempre trae munición. No se exige explorar muebles ni buscar objetos pequeños entre el césped.

El [catálogo completo de esta propuesta](CATALOGO-LOOT.csv) contiene 119 definiciones. Hay 114 candidatas a generación, cuatro cartuchos derivados al abrir paquetes y una caja heredada. Cada fila expresa la masa en gramos por unidad, el rectángulo de una pila, el límite de unidades, el nivel mínimo, el peso relativo de selección, la afinidad y el destino funcional. Cifras de diseño para probar. Un peso cero excluye del sorteo. Los ocho identificadores actuales se conservan. Aún faltan recursos visuales, sonidos y reglas de uso para los objetos nuevos.

### Presupuesto por núcleo y reposición mínima

| Núcleo | Nivel | Reparto por ciclo | Minutos |
|---|---|---|---|
| Puerto Viejo o Santa Bruma | T1 | 8 civiles por localidad | 15 |
| Granja o aldea | T1 | 2 civiles y 2 agrícolas | 15 |
| Ciudad y hospital | T2 | 8 urbanas y 4 sanitarias en conjunto | 25 |
| Paso Norte | T2 | 10 urbanas y 2 sanitarias | 25 |
| Cantera, astillero o muelles industriales | T2 | 7 industriales por núcleo | 25 |
| Isla de Cuarentena | T3 | 4 sanitarias y 2 tácticas | 40 |
| Aeródromo o base militar | T3 | 10 tácticas por recinto | 40 |
| Destacamentos 45 a 50 | T3 | 3 tácticas por puesto | 40 |
| Búnker | T4 | 4 reforzadas | 60 |

Presupuesto máximo, sujeto a anclajes verificados. El hospital consume parte de la cuota de Ciudad. Un anclaje tiene un único propietario. Prevalece el recinto específico sobre la localidad. Excluir puertas, puntos de entrada, pasos de IA, agua y bases construidas. Un anclaje inválido reduce existencias hasta encontrar reemplazo válido. Validar en el editor el apoyo, orientación y espacio de apertura en dos niveles de zoom.

### Sorteo reproducible

1. Al crear cada ciclo, fijar identificador de mundo, núcleo, anclaje, número de ciclo y versión del catálogo. El servidor conserva el resultado y su revisión. Las sesiones comparten existencias. Separar el generador aleatorio de la IA y del clima. El motor admite semillas reproducibles, pero [Godot 4.6](https://docs.godotengine.org/en/4.6/classes/class_randomnumbergenerator.html) advierte que el algoritmo puede cambiar. Persistir los resultados evita regenerar contenido al actualizar.
2. Elegir uniformemente un entero entre ambos extremos de pilas. En cada caja civil T1 reservar primero víveres y en cada sanitaria reservar medicina. Cada reserva consume un espacio.
3. Elegir familia con estos pesos del contrato. Si quedan menos de dos espacios o ya hay arma, retirar la columna de armas y normalizar las demás. Excluir familias sin candidatos válidos. Cuando sale un arma generar inmediatamente una caja de su calibre en otra pila.

| Nivel | Pilas | Víveres | Medicina | Ropa | Herramienta | Munición | Arma | Accesorio |
|---|---|---|---|---|---|---|---|---|
| T1 | 2–3 | 42 | 10 | 20 | 18 | 6 | 2 | 2 |
| T2 | 3–4 | 22 | 15 | 17 | 12 | 17 | 7 | 10 |
| T3 | 3–5 | 8 | 12 | 20 | 6 | 25 | 12 | 17 |
| T4 | 4–6 | 5 | 10 | 18 | 5 | 25 | 15 | 22 |

4. Dentro de la familia admitir nivel mínimo igual o inferior. Multiplicar el peso por 3 si la afinidad coincide, por 1 en otro caso. Urbana usa afinidad civil y reforzada usa táctica. Multiplicar además por 2 si el nivel mínimo coincide con el nivel de caja. Ordenar por ID y elegir proporcionalmente. La especialización de zona modifica los artículos dentro de una familia. No altera las tasas globales por categoría. En taller industrial reservar la **primera tirada de herramienta que ocurra** para `nail`, `hinge`, `hammer` o `saw` según pesos, una vez por núcleo y ciclo. Si no sale herramienta se pierde la oportunidad.
5. Cantidad uniforme de una a dos unidades hasta el máximo de pila. Excepciones para clavos 10–25, tablones 2–4 y herrajes 1–3. Cada unidad de munición generada es un paquete sellado. Durabilidad de equipo entre 55 y 100 de 100, en enteros. Evitar repetir equipables únicos dentro de la caja mientras quede otra alternativa. Permitir repetir consumibles en pilas separadas. Rechazar el catálogo antes de publicar si una garantía carece de candidatos.

## Armas, cargadores y compatibilidad

| ID | Paquete → cartuchos | Alimentación | Accesorios por ID |
|---|---|---|---|
| pistol | box9 → 20 round9 | mag12 | light_s, dot_s |
| shotgun | box12 → 10 round12 | tubo 5 y recámara 1 | light_l, saddle |
| hunter | box308 → 10 round308 | interno 5 | scope4, sling |
| smg | box9 → 20 round9 | mag25 | dot, stock, light_l |
| rifle | box556 → 30 round556 | mag30 | dot o scope4, grip, light_l |
| precision | box308 → 10 round308 | mag10 | scope4 o scope8, bipod, sling |

Entregar el arma vacía con su cargador extraíble vacío instalado cuando corresponda. El cargador es una instancia dependiente con identidad, masa y desgaste. Desmontarlo requiere espacio. Un receptor por ranura. Una luz corta no ocupa una ranura de mira. La banda de cartuchos no aumenta la capacidad del tubo. El límite actual de seis de la escopeta se conserva al separar recámara y tubo. Al abrir una caja, validar antes el espacio para todos los cartuchos y descontar el paquete una vez. La suma de gramos se conserva sin embalaje adicional. Mantener `ammo` con su comportamiento previo solo en partidas antiguas hasta aprobar migración. Nunca convertirla en cuatro paquetes.

## Interacción e inventario

- A 1,8 m con visión directa, E o botón contextual abre caja y mochila. En PC arrastrar, R para girar donde se admita y Esc para cancelar. En táctil tocar origen, destino y confirmar cantidad, con botón de rotación. Soltar en Cercanía crea un objeto del jugador. Cerrar por daño, distancia, pérdida de visión o muerte. Mostrar incompatibilidad y peso antes de confirmar.
- La variante de Bahía usa 8 × 6 con giro. M03 describe una variante sin cuadrícula. Para la prueba local usar las dimensiones del CSV. Resolver esa diferencia con dirección antes de convertirlo en contrato global. Los accesos rápidos conservan referencias. No permitir bolsas anidadas. Mapear funda a `belt`, hombro a `shoulder` o `secondary`, chaleco a `vest`, manos a `hands`. Cintura y funda son distintas. Reservar hasta implementación las ranuras nuevas. El equipo guardado no protege.
- Una caja de mundo, un paquete de balas y un almacén de base tienen identidades y ciclos distintos. Un almacén construido nunca se rellena automáticamente. El visor solo muestra objetos autorizados en alcance. En cada traslado validar actor, vida, revisión, instancia, origen, destino, estado, cantidad, límites y acceso. Una operación repetida devuelve el resultado anterior. Si falta capacidad conservar el estado inicial completo.
- Consumir, deteriorar, reparar, construir, gastar combustible y abandonar objetos son salidas de la economía. Repartir o equipar conserva cantidades. Para la [caseta de construcción](PROPUESTA-CONSTRUCCION.md) 29 tablones, 58 clavos y 3 herrajes pesan 41 784 g. En tres viajes caben 10, 10 y 9 tablones repartidos en dos pilas por viaje, más clavos y herrajes. Probar con martillo y provisiones. El aserrado suministra madera adicional cuando esté disponible. Registrar por separado viajes y tiempo de búsqueda de herrajes.

## Persistencia y abuso

Registrar la primera aparición del ciclo y la última presencia. Una caja saqueada conserva sus restos hasta el siguiente ciclo autorizado. Exigir simultáneamente el mínimo de la tabla y 120 s sin nadie a 100 m ni con visión directa. Al iniciar el siguiente ciclo retirar restos y reemplazar caja una sola vez. No acumular ciclos tras un apagado. Cerrar la ventana, morir, reconectar o cambiar de sector no vuelve a tirar. Si retrocede el reloj congelar la reposición y alertar.

El servidor serializa operaciones sobre una caja y registra de forma indivisible ambas existencias, revisiones y recibo de solicitud. Aplicar el principio de [confirmación atómica documentado por SQLite](https://www.sqlite.org/atomiccommit.html) sin imponer un motor de datos. No enviar semillas ni contenidos antes de abrir. Al chocar dos solicitudes sobre una unidad, una gana y la otra recibe revisión actualizada. Simular caída entre cada escritura, reconexión con mensaje duplicado, revisión obsoleta, cantidades negativas, caja cerrada y cambio de dueño.

## Evidencia de diseño y siguiente decisión

Simulación independiente en Python de la **selección de familias**, 10 000 cajas por nivel. Semilla `1407 + nivel` por serie, entero uniforme inclusivo para pilas y `random.choices` de las siete columnas en orden, sin tiradas de objetos. Perfil civil en T1 y sin reserva sanitaria en los demás. Se comprobó que cada arma tuviera otra pila libre y que no hubiera una segunda arma.

| Nivel | Pilas totales | Cajas con arma | Probabilidad observada |
|---|---|---|---|
| T1 | 25 014 | 96 | 0,96 % |
| T2 | 35 158 | 1 683 | 16,83 % |
| T3 | 39 910 | 3 182 | 31,82 % |
| T4 | 50 076 | 4 736 | 47,36 % |

En la costa civil una caja de dos pilas nunca contiene arma por la reserva alimentaria. Con ocho cajas independientes la probabilidad teórica de alguna arma es 7,73 % por localidad y ciclo. Revisar antes de retirar la pistola inicial. Medir tiempo hasta primera bebida, arma utilizable y reparación de base, cajas vacías por hora, concentración de armas por grupo y población por zona. Comparar 1, 16 y 64 jugadores como escenarios de prueba.

Validación documental realizada sobre IDs únicos, pesos, dimensiones, niveles, gramos, pilas y disponibilidad de las siete familias. Queda pendiente en la fase autorizada ejecutar el sorteo de objetos en Godot, 10 000 cajas por nivel y perfil, verificar compatibilidad, inventario lleno, cortes de conexión y recorrer costa, ciudad, base y búnker. Exigir revisión independiente antes de habilitar servidor o cambiar la cola.
