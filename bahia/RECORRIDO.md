# Bahía del Vigía · Survival local para PC

En Zona Cero elige **Jugar local → Bahía del Vigía**. También puedes arrancar directamente con `godot --path . -- --bahia`. Pulsa M para consultar el mapa y Esc para pausar o salir. Entrenamiento conserva el escenario anterior.

Mantén el botón derecho para apuntar y dispara con el izquierdo. C cambia a cuclillas y Z alterna entre estar de pie y tumbarse. Si no hay sitio, aléjate de la pared o gira en paralelo a ella. Con WASD te arrastras y Mayús no permite correr tumbado. La cobertura baja puede bloquear tanto la visión como los disparos.

La prueba `godot --headless --path . --script res://tests/bahia_posturas.gd` verifica paredes, puertas, orillas, giros, cobertura y trayectorias con un escenario pequeño de física.

La sesión usa la simulación local con 10 supervivientes controlados por el juego y 12 infectados. La población se concentra cerca del jugador. El progreso se pierde al salir. El servidor y Battle Royale todavía conservan sus mapas actuales.

Para probar el menú, la partida y la vuelta a Entrenamiento con una ventana gráfica usa `godot --audio-driver Dummy --path . --script res://tests/bahia_local.gd`. Las capturas se guardan en `user://BahiaLocal*.png`.

## Recorrido de inspección

En el recorrido, L recorre siete vistas del sector este de la base militar. Incluye seis barracones, dos puestos de control, cuatro torres de vigilancia y nueve vehículos ambientales. Las torres no se pueden escalar.

Desde la raíz en Windows, abre [Probar Bahia.cmd](../Probar%20Bahia.cmd). Usa Godot 4.6.3 en el PATH o indica la ruta del ejecutable en GODOT_EXE. El primer arranque importa los modelos y puede tardar varios minutos. No necesitas los archivos del escritorio del autor. Para abrir desde una terminal con Godot instalado, ejecuta desde la raíz

```sh
godot --headless --path . --import
godot --path . --script res://bahia/recorrido.gd
```

El recorrido arranca en Puerto Viejo. Camina hacia el umbral de madera. Al acercarte se oculta la envolvente exterior y al alejarte se restablece cuando deja de tapar al personaje. Los edificios de varias plantas tienen una sola planta transitable en esta vista. Se conservan los materiales y las distribuciones de la prueba local.

| Teclas | Acción |
| --- | --- |
| WASD y Mayús | Caminar y correr |
| J y K | Lugar secundario anterior y siguiente |
| H | Visitar la siguiente de 388 entradas |
| 1 a 4 | Puerto Viejo, Santa Bruma, Ciudad y Paso Norte |
| 5 a 7 | Aeródromo, base militar y búnker |
| 8, 9 y 0 | Cantera, Isla de Cuarentena y Astillero |
| B | Puente del valle |
| Tab pulsada | Ver la isla completa, los destinos, el ferrocarril y la posición del jugador |
| P | Recorrer los 16 puntos de aparición propuestos |
| M pulsada | Consultar las rutas y las zonas de infectados |
| Z y X | Acercar y alejar la cámara exterior |
| G | Alejar la cámara para ver la forma del barrio |
| Esc | Salir |

La vista mantiene el plano isométrico de la isla de 8 × 8 km. Los sectores se montan en memoria para inspección. El archivo generado `user://Bahia.json` contiene parcelas, entradas, distribución, zonas y puntos propuestos. Los vehículos son decorativos. Las zonas y los puntos no generan infectados ni jugadores en red. El recorrido no usa el servidor, no cambia los datos de las partidas y no sustituye la escena principal.

## Entre los once destinos

El atlas indica [56 paradas con coordenadas](PARADAS.md). Los círculos rojos identifican los seis recintos militares de las paradas 45 a 50. Las teclas J y K recorren su lista. La ruta empieza con el faro, el hospital y el campo municipal. Sigue por estaciones, granjas, gasolineras, barrios y campamentos. La calle de cada barrio desemboca en la red principal. El comprobador usa el cuerpo del personaje para verificar el recorrido de acceso desde esa red.

Las 388 entradas incluyen 242 viviendas. Los edificios grandes usan interiores adaptados a una sola planta para la cámara isométrica. Los cultivos, los vehículos y las tiendas de campaña son ambientales. La vegetación de las áreas antes reservadas se calcula tras situar los edificios y los caminos. Al modificar una parcela hay que volver a comprobar accesos, posición de árboles y límites del agua.

![Cultivos y caserío](../capturas/BahiaCultivos.png)

## Luz y materiales del recorrido

La cámara conserva la proyección ortográfica. El sol lateral, el cielo HDR y las sombras de contacto se configuran en `recorrido.gd` y `arte_alfa.gd`. La lente usa la profundidad de pantalla para oscurecer encuentros entre superficies. Su coste depende de la resolución.

Los mapas de normales de pradera, roca y hojarasca modifican la iluminación sin mover el terreno. Las calzadas y los patios usan variaciones de rugosidad, desgaste y grava. La espuma y los reflejos del mar tampoco cambian la altura del agua. La vista general usa menos detalle para mantener legibles las rutas.

Para comparar barrios, visita la parada 22 con su paseo ajardinado, la 25 con plataformas de madera y la 28 con espacios de carga. Usa G para comprobar la distribución de las tiendas y Z para examinar las superficies.

## Aeródromo

Pulsa **F** para recorrer siete vistas de la plataforma oeste, los hangares, las calles de rodaje y los extremos de la pista. Usa `-- --pista` para comenzar en la plataforma o `-- --aerodromo` para guardar las siete capturas en la carpeta de usuario de Godot.

[El aeródromo](aerodromo.gd) añade cuatro hangares visitables y siete aviones abandonados. Los aviones y vehículos son estáticos. La prueba `--check` recorre tres líneas longitudinales de la pista, tres calles de rodaje y los accesos a los cuatro hangares.

![Plataforma oeste](../capturas/BahiaAerodromo.png)

![Pista y alrededores](../capturas/BahiaPista.png)

## Puerto Viejo y astillero

Pulsa **N** para alternar entre cuatro vistas del astillero y tres de Puerto Viejo. Usa `-- --puerto` para empezar en el muelle del astillero o `-- --puertos` para guardar las siete capturas en la carpeta de usuario de Godot.

[Puertos](puertos.gd) distribuye embarcaciones, marcas de seguridad, defensas y carga. Las embarcaciones y las grúas son ambientales. La prueba `--check` comprueba que el centro de cada casco esté sobre agua y verifica el paso del personaje por el centro y los dos laterales de cada muelle.

![Puerto Viejo](../capturas/BahiaPuertoViejo.png)

![Astillero](../capturas/BahiaAstillero.png)

## Puentes y riberas

Pulsa **V** para alternar entre los diez extremos de los cinco puentes. Usa `-- --puente` para empezar en el primer acceso o `-- --puentes` para guardar las diez capturas en la carpeta de usuario de Godot.

[Puentes](puentes.gd) mantiene las barandas alineadas con las curvas de asfalto. [Riberas](riberas.gd) coloca las señales de advertencia, los vehículos y la escollera. La prueba `--check` comprueba el paso del personaje por el eje y por dos líneas paralelas a 1,25 m. Las rocas y plantas de las orillas son decorativas.

![Acceso al puente](../capturas/BahiaRibera.png)

## Señalización de los accesos

Pulsa **T** para recorrer 16 entradas de pueblos y avenidas. Usa `-- --cartel` para comenzar en la primera o `-- --carteles` para guardar las vistas en la carpeta de usuario de Godot. **Z** acerca la cámara.

[Señales](senales.gd) calcula los metros desde el eje de la vía a la altura del cartel hasta la parada de visita. Suma los segmentos restantes del ramal y redondea al metro. La flecha indica el sentido de avance en la proyección isométrica. Los carteles verdes corresponden a pueblos y los azules a avenidas. Los límites de 30 en tierra y 60 en asfalto son ambientales.

![Cruce señalizado](../capturas/BahiaCruce.png)

## Carreteras y caminos rurales

Pulsa **R** para alternar entre cuatro ejemplos de carretera y cuatro de camino rural. Usa `-- --arcen` para empezar en la primera carretera o `-- --arcenes` para guardar ocho vistas en la carpeta de usuario de Godot.

[Arcenes](arcenes.gd) sitúa restos de vehículos y señales de advertencia en los márgenes. Los coches y postes tienen colisión. Las piedras, helechos y ortigas son decorativos y se cargan en grupos cerca del personaje. La prueba `--check` comprueba el paso por el centro de la vía en cada emplazamiento.

![Carretera](../capturas/BahiaCarretera.png)
![Camino rural](../capturas/BahiaCaminoRural.png)

## Calles comerciales

Usa `-- --parada=51` para comenzar en Mercado central. Los cuadrados azules del atlas corresponden a las paradas 51 a 56. Las paradas 21 a 29 y 42 conservan veinte edificios cada una. Dos de ellos abren a las vías laterales y un paseo atraviesa la manzana entre las dos calles. En las seis avenidas, una tienda orientada hacia la plaza da paso a una calle que gira hacia el aparcamiento. Cada avenida conserva seis viviendas y cuatro comercios.

### Patios entre edificios

[Patios](patios.gd) distribuye huertos elevados, bancos con macetas, terrazas y zonas de trabajo con carretillas en las parcelas rectas de 18 m. El lateral amueblado ocupa la franja situada entre la fachada y la cerca corta. Los edificios girados en las esquinas conservan su acceso lateral. La decoración no se recoge.

La prueba `--check` desplaza el cuerpo del personaje por el lateral de cada patio a lo largo de 6,2 m. Al ajustar las cercas, comprueba también el extremo de la manzana junto a la marquesina.

### Puestos y terrazas

Las 16 plazas tienen 36 espacios de venta y terraza. Mercado central (51) y Mercado de Paso Norte (56) tienen cuatro cada uno. Las demás plazas tienen dos. [Mercados](mercados.gd) define las combinaciones de puestos de madera, carritos de comida, carpas de fruta y terrazas con sombrilla. Las cajas y cestas son ambientales. El recorrido no incluye compraventa ni recogida de mercancía.

![Mercado central](../capturas/BahiaPuestos.png)

### Identidad de las localidades

En [identidades.gd](identidades.gd), cada número de parada selecciona las viviendas, el pavimento, el color y tres grupos de objetos. Las casas usan el mismo sistema de interiores que el resto del recorrido. Los objetos de las plazas son ambientales.

| Parada | Rasgos visibles |
| --- | --- |
| 21 · Cruce | Taller al aire libre, camioneta y conos |
| 22 · Colina | Casas de entramado, fuente y jardín |
| 23 · Molino | Pozo, tractor, pacas y casas de campo |
| 24 · Sierra | Chalets, cabañas y leña junto al pozo |
| 25 · Lago | Canoas y quiosco sobre losas gris verdoso |
| 26 · Pescadores | Barca, cestos y banco de trabajo |
| 27 · Ferroviaria | Ladrillo, señal ferroviaria y marquesina |
| 28 · Portuario | Hormigón gris, contenedor y carretilla elevadora |
| 29 · Ribera | Casas costeras, terracota y quiosco |
| 42 · Universidad | Estantes, libros y bancos alrededor de la fuente |
| 51 · Mercado central | Estantería comercial, cajas y mostrador |
| 52 · Estación | Marquesina, bancos y señal ferroviaria |
| 53 · Ensanche | Bloques altos y explanada clara con fuente |
| 54 · Puerto Viejo | Ancla y barca sobre adoquines fríos |
| 55 · Alameda | Terraza y jardineras en el paseo de Santa Bruma |
| 56 · Paso Norte | Mercado agrícola con tractor y pacas |

![Plaza y calles laterales](../capturas/BahiaPlaza.png)

Pulsa G para ver el trazado, X para volver a la calle y Z para examinar los detalles. Los quioscos, las carpas y las sombrillas se ocultan cuando se interponen entre el personaje y la cámara. Los vehículos abandonados tienen colisión. Las bolsas, cajas pequeñas y conos son decoración y no se recogen.

![Vehículos junto a la acera](../capturas/BahiaAbandono.png)

La opción `-- --barrios` guarda dieciséis vistas isométricas a distintas distancias en la carpeta de usuario de Godot, con nombres como `Barrio21.png` y `Barrio52.png`. La prueba `--check` recorre también los dieciséis paseos, los veintiséis accesos reorientados y los veinte enlaces entre calles. Comprueba el recorte y la reaparición de los quioscos.

![Mercado central](../capturas/BahiaMercado.png)

Las tiendas abren al acercarse por el umbral. Panaderías, farmacias, cafeterías, ferreterías, tiendas de alimentación y librerías tienen interiores propios. Los productos son decorativos. La prueba `--check` verifica también el paso entre el eje de la calle y las 160 entradas añadidas. Para capturar solo los seis tipos de comercio, ejecuta el recorrido con `-- --foto --tiendas`.

![Cafetería](../capturas/BahiaCafe.png)

## Bases, bosque e interiores

Abre el recorrido con `-- --parada=45` para visitar el destacamento del aeródromo y pulsa K para seguir hacia las demás guarniciones. Cada recinto tiene tres edificios accesibles, un patio de servicio y una calle que enlaza con la red de caminos. Los vehículos son decorativos. El bosque se distribuye en celdas de 100 m y usa una muestra candidata cada 10 m. Se respetan los claros de las parcelas y las vías de acceso.

![Destacamento del aeródromo](../capturas/BahiaDestacamento.png)

Las viviendas combinan diferentes camas, tapizados, mesas y utensilios según la parcela. La cámara mantiene bajas las paredes delanteras. El hospital, la iglesia, la estación, las instalaciones militares, las naves y el faro tienen distribuciones propias en `locales.gd`. Los muebles pequeños son decorativos, sin inventario ni recogida en el recorrido.

![Iglesia](../capturas/BahiaIglesia.png)

## Orillas y fachadas

Con `-- --parada=1` se ve el Faro de Puerto Viejo. Acércate al agua con WASD y pulsa Z para inspeccionar las piedras y la franja de arena húmeda. La espuma se mueve sobre un plano. La arena y el agua usan la misma textura de distancia calculada por `isla.gd`. Las ondulaciones del borde son visuales y no cambian el límite de paso.

![Orilla del faro](../capturas/BahiaFaro.png)

En la parada 22, compara la madera de la casa azul con los muros de los edificios abandonados. Las ventanas laterales añadidas a cinco modelos son decorativas y se ocultan con la fachada al entrar. El hospital conserva sus ventanas originales. Las casas modulares de la primera alfa conservan su material y añaden cantoneras y zócalos.

## Comparar el paisaje

Usa `-- --parada=22` para ver el Barrio de la colina y `-- --parada=10` para el Caserío del valle. En el barrio, comprueba que los dos frentes de casas comparten una sola calle y que la vegetación trasera deja visibles los umbrales. En el caserío, busca la sombra del molino, los surcos y el paso entre los setos.

![Barrio de la colina](../capturas/BahiaColina.png)

El bosque se distribuye sobre una cuadrícula de 9 m con variación de posición y densidad. Tras despejar las parcelas, el recorrido recupera arboledas en las afueras y árboles de menor porte entre las casas. En las 16 manzanas con plaza se reservan franjas para helechos y ortigas. Para inspeccionar las lindes, abre la parada 24 y pulsa G.

Las fachadas usan marcas de lluvia y humedad en el zócalo. Las ventanas laterales de los modelos compatibles se ajustan según el ancho de cada malla. Las cornisas y contraventanas se ocultan junto con el exterior al entrar.

El detalle de hierba y hojarasca se genera alrededor del jugador en 25 celdas de 32 m de lado. Las semillas dependen de las coordenadas. Al volver a un lugar se recupera la distribución. Los patios, campos y vías tienen tratamiento propio. Los objetos pequeños de ambiente no son botín ni añaden colisiones.

## Recorrido de costa y zonas de trabajo

Desde Puerto Viejo, sigue el camino al este hasta el embarcadero. El astillero queda en la orilla occidental del sector industrial G7 y conecta con el final de la carretera. La clínica de Cuarentena ocupa la isla del norte de la bahía. La cantera tiene maquinaria y un taller. La vía férrea es una referencia visual estática con dos apartaderos. Los trenes, la natación y la navegación quedan fuera de este recorrido.

La luz, los materiales de la calle, las hierbas del arcén, los objetos de campo y el tratamiento de cámara proceden de la primera alfa. Las casas conservan el recorte isométrico. El relieve sigue plano.

![Mapa general](../capturas/BahiaGeneral.png)

![Paso Norte](../capturas/BahiaPasoNorte.png)

## Comprobación

```sh
godot --headless --path . --fixed-fps 60 --script res://bahia/recorrido.gd -- --check
godot --headless --path . --script res://tests/isla_test.gd
godot --path . --script res://bahia/recorrido.gd -- --foto
```

El primer comando comprueba las once posiciones de visita, el circuito ferroviario y los dos muelles, la carga de 155 modelos, los accesos y el retorno de cada exterior. En 242 viviendas recorre desde el pasillo las cuatro estancias y regresa. El segundo comprueba la isla y los puentes. El tercero genera dieciocho vistas de referencia en `user://BahiaInterior0.png` a `user://BahiaInterior17.png`. Para entrar directamente en la base, añade `-- --sector=6` al comando de recorrido normal.

Los argumentos opcionales `-- --galeria` y `-- --atlas` guardan las once vistas de los destinos y la carta general en el directorio de usuario de Godot. Para visitar el puente se usa `-- --sector=11`.

Para recorrer los 56 puntos y guardar capturas en la carpeta de usuario, añade `-- --comarcas`. Los archivos se numeran de `Destino11.png` a `Destino66.png`. Usa `-- --parada=10` para ir directamente al caserío del valle.

## Recarga y heridas en Survival local

Dispara y pulsa **R** con munición de reserva. El panel del arma muestra el tiempo restante en décimas de segundo y una barra de progreso. Cambiar de arma cancela la recarga. La munición se transfiere al terminar.

Con menos de 46 puntos de salud aparece una cojera gradual. Una pérdida de más de 3 puntos entre actualizaciones activa gotas durante 3,2 segundos. Son efectos visuales. No reducen la velocidad ni descuentan salud adicional.

Con salud incompleta y un botiquín, pulsa **3**. El juego aplica la cura al consumirlo. El gesto dura 1,5 segundos y deja una venda temporal en el antebrazo. El personaje guarda el arma automáticamente. Mientras se venda no puede disparar, apuntar, recargar, saquear ni cambiar de arma. Al terminar recupera el arma con la misma munición. La venda no ocupa una ranura de ropa.

El banco de poses de Godot en `tests/cast.gd` genera las vistas de [los cuatro rostros](../capturas/Players-portraits.png), [la recarga con el HUD de la pistola](../capturas/Players-reload_hud.png) y [la herida y el vendaje](../capturas/Players-treatment.png). En la última, Bruno recibe el impacto y los otros tres muestran diferentes fases del vendaje.

## Recursos

El [inventario de fuentes](../models/bahia/sectores/fuentes.json) registra origen, licencia CC0 y SHA-256 de cada GLB de Mint y cada JPG de Poly Haven. Los nombres del campo model corresponden al archivo con extensión .glb. Godot extrae sus mapas de textura durante la importación. Los mapas PBR independientes incluyen color, normal OpenGL y oclusión, rugosidad y metalicidad. Mantén los originales al actualizar el inventario.

![Apartamento en Godot 4.6.3](../capturas/BahiaApartamento.png)
