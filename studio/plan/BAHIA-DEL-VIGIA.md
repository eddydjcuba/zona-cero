# Bahía del Vigía · mapa objetivo

[Plan de producción](PLAN.md) · [Contrato del mundo](MUNDO.md) · [Catálogo de arte](BAHIA-ARTE.md)

La imagen «Mapa táctico de Bahía del Vigía.png» facilitada por la dirección es la referencia de composición. Se conserva fuera del repositorio hasta confirmar su procedencia y permiso de redistribución. Esta ficha traduce sus lugares a un diseño construible. No afirma que sus edificios, 8 km de terreno ni 64 plazas estén implementados.

## Escala y coordenadas

El destino es una **isla rodeada de mar** dentro de un marco de diseño de 8.000 × 8.000 m. Ese marco no es terreno firme: el litoral tiene agua al norte, este, sur y oeste. X aumenta al este, Y al sur. Las celdas A–H y 1–8 miden 1.000 × 1.000 m cada una. La posición indicada es un centro de diseño aproximado en metros. Antes de crear un terreno definitivo se contrastará cada costa, cauce y carretera con la referencia y con una prueba de trayecto a pie. La alfa actual ocupa 128 × 128 m y sus guardados no se pueden abrir como si ya midieran 8 km.

| Lugar | Celda y centro propuesto | Papel en la partida | Primera prueba física |
| --- | --- | --- | --- |
| Aeródromo | B2 · (1.650, 1.750) | Instalación de riesgo alto con pista, hangares y accesos abiertos | Entrar desde bosque y abandonar el perímetro por dos rutas. |
| Búnker | D1 · (4.050, 950) | Riesgo extremo en montaña, acceso limitado | Confirmar llegada a pie, cobertura y salida sin caída. |
| Base Militar | G2 · (6.550, 1.950) | Riesgo alto con varias entradas y patrullas | Comprobar perímetro, rutas ocultas y líneas de tiro. |
| Ciudad de la clínica | B4 · (1.550, 4.050) | Riesgo medio, medicina, edificios densos | Seguir una manzana sin perder orientación. |
| Paso Norte | D4 · (4.000, 4.050) | Nudo de carretera, intercambio y emboscadas | Identificar cuatro salidas y dos coberturas útiles. |
| Cantera | G4 · (6.750, 4.200) | Trabajo y materiales con vista abierta | Entrar por camino de servicio y retirarse de una posición elevada. |
| Puente del valle | D6 · (4.100, 5.850) | Paso disputado hacia la costa | Encontrar cruce alternativo antes de bloquearlo con amenazas. |
| Puerto Viejo | B7 · (1.450, 6.850) | Comienzo costero, suministros comunes y muelles | Ir del pueblo al agua y volver con carga. |
| Isla de Cuarentena | D7 · (4.150, 7.100) | Medicina y riesgo aislado | Acercarse en embarcación y disponer de retirada. |
| Santa Bruma | D8 · (4.050, 7.750) | Población costera de entrada | Encontrar agua y una salida terrestre o marítima. |
| Astillero | G7 · (6.750, 7.050) | Industria naval, reparación futura | Recorrer un muelle sin caer ni quedar encerrado. |

Las etiquetas TIER 1–4 de la referencia expresan riesgo y recompensa, no una prohibición de paso. El litoral ofrece equipo básico, la ciudad más medicina y los recintos militares equipo raro con mayor exposición. Nunca hacer de un solo lugar la fuente exclusiva de agua, vendajes o munición inicial.

## Estructura que habrá que construir

1. Macizo montañoso al norte y bosques con claros. El búnker se integra en la montaña. El aeródromo ocupa la llanura noroeste y la base militar la meseta noreste.
2. El río nace al norte de Paso Norte, lo bordea y desemboca en la bahía. Su anchura, corriente, vados y cauce se fijarán con una prueba de navegación y visibilidad. El gran puente del sur conecta rutas costeras. Habrá un segundo cruce viable para evitar un único bloqueo permanente.
3. La carretera principal conecta Aeródromo, Ciudad, Paso Norte, Base, Cantera, costa y Astillero mediante curvas reconocibles. Caminos de tierra llevan a granjas, miradores y retiros. Cada lugar importante tendrá al menos dos entradas practicables.
4. Un ferrocarril recorre el perímetro con estación o desvío en el oeste y en el este. Será referencia visual primero. Los trenes móviles requieren otro contrato y pruebas de red.
5. La bahía incluye litoral rocoso, Puerto Viejo, Santa Bruma, Isla de Cuarentena y Astillero. El mar rodea también la costa norte y el extremo occidental y oriental. Las rutas de lancha son propuestas de navegación. La costa debe permitir primero nadar y salir por puntos marcados.

## Construcción por sectores

La malla de 1 km permite reservar y revisar cada sector. La simulación persistente, IDs y coordenadas pertenecen al servidor aunque un cliente descargue arte lejano. La distancia de dibujo no autoriza enviar posiciones de rivales ocultos. La **primera prueba visual aislada** será Puerto Viejo B7: un solo sector de costa, relieve y agua, sin declarar que el pueblo, el servidor o el mapa completo están construidos. Se revisarán escala, transición entre tierra y mar, visibilidad isométrica y procedencia de cada recurso. Solo después se planificará el sector adyacente y se comprobará la continuidad del borde común. Para la primera entrega jugable de Survival sigue previsto Paso Norte y el trayecto occidental hasta la Ciudad de la clínica. Cada sector integrado se aprueba a pie, en red y con una vista aérea antes de ensamblar el siguiente.

La [vista piloto B7](../../bahia/README.md) registra la primera pasada. La orilla corta el borde sur de B7 cerca de X 1.500 m; B8 debe continuar ese punto. La escena está separada de Survival y no cierra ZC-03 ni sustituye la prueba jugable de M05.

El objetivo de 64 jugadores requiere medir y rediseñar relevancia de red, navegación, carga, persistencia y ancho de banda. Las 16 conexiones de la alfa no prueban ese objetivo. No cambiar el límite por una cifra sin una prueba de capacidad sostenida con el mapa real.

## Cámara isométrica y posible primera persona

Separar la geometría física de los trucos de ocultación de techo. Toda pared, suelo, puerta, ventana, barandilla, escalera y borde de acantilado tiene tamaño y colisión coherentes en metros. Preparar interiores navegables a altura humana, materiales visibles de cerca, techos con caras interiores y mallas de detalle que no dependan de la cámara ortográfica. Un árbol dibujado como mancha puede llenar la distancia, pero no será cobertura física si el servidor no la valida.

La primera persona es una opción futura, no un modo ya prometido. Antes de extenderla, crear una prueba en Paso Norte con caminar, girar, mirar por ventana, abrir puerta, apuntar, recargar y recibir disparos. Revisar ventaja de visión, mareo, cámara y animación de brazos entre ambas vistas. Ajustar reglas de PvP a evidencia, no a la perspectiva elegida.

## Criterio de aceptación del mapa completo

Se podrán recorrer a pie todos los lugares y regresar por una ruta distinta. El mapa y la brújula corresponderán al terreno. Ningún puente, puerta o costa permitirá atravesar una pared ni dejará al jugador sin salida. Dos clientes, en Bajo y Ultra, recibirán la misma cobertura y el mismo resultado de combate. El equipo documentará tiempos de viaje, densidad, semillas, carga de sectores y restauración después de cerrar el servidor. El resultado se juzgará dentro del juego, no solo en la vista táctica.
## Excepción de prioridad para la prueba local de Bahía

Dirección autorizó incorporar al repositorio el recorrido local de la isla, los sectores y las plantas amuebladas ya probadas en PC. Esta excepción se limita a la demostración aislada de la rama del mapa, con base en 140ca99. Se mantienen la entrada principal, las reglas de Survival y Battle Royale y la autoridad del servidor. Las mejoras gráficas se aplazan.

La comprobación de este cambio exige importar los recursos desde el proyecto y probar accesos, retirada del techo, colisiones y circulación por las viviendas. La revisión del recorrido no cierra ZC-03 ni habilita la fila siguiente. La integración en partida y la validación de red siguen sujetas a la cola.

### Continuación visual del recorrido

Por indicación de dirección se retoma el acabado del mapa de prueba con el arte de la primera alfa. Se priorizan los once destinos, su identificación y la continuidad visual en la isla plana. La comprobación incluye el recorrido isométrico, los accesos y una comparación visual con la alfa. La excepción sigue limitada a la demostración. No cambia la cola de Survival ni acredita la aceptación del mapa en red.

## Excepción de prioridad para integrar Bahía

Dirección autoriza incorporar Bahía al juego por fases a partir de c2cc28c. Primero se integra Survival local en PC con las mecánicas, ambientación y colores del juego. Se conserva la prueba aislada para revisar el arte. La ampliación militar solicitada forma parte del mapa. El servidor y Battle Royale mantienen el escenario anterior hasta las fases siguientes.

Verificar el arranque, aislamiento de partidas, aparición, desplazamiento, colisiones, botín, combate e interiores antes de extender la integración a la red. Esta excepción no cierra ZC-03 ni las tareas pendientes de la cola.

[Propuesta de personajes, criaturas, territorios y cajas](BAHIA-SURVIVAL.md) para las siguientes etapas de Survival local.
