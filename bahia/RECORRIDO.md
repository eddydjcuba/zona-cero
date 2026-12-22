# Bahía del Vigía · recorrido local para PC

Desde la raíz en Windows, abre [Probar Bahia.cmd](../Probar%20Bahia.cmd). Usa Godot 4.6.3 en el PATH o indica la ruta del ejecutable en GODOT_EXE. El primer arranque importa los modelos y puede tardar varios minutos. No necesitas los archivos del escritorio del autor. Para abrir desde una terminal con Godot instalado, ejecuta desde la raíz

```sh
godot --headless --path . --import
godot --path . --script res://bahia/recorrido.gd
```

El recorrido arranca frente a la primera puerta. Camina hacia el umbral de madera. Al acercarte se oculta la envolvente exterior y al alejarte se restablece cuando deja de tapar al personaje. Los edificios de varias plantas tienen una sola planta transitable en esta vista. Se conservan los materiales y las distribuciones de la prueba local.

| Teclas | Acción |
| --- | --- |
| WASD y Mayús | Caminar y correr |
| H | Visitar la siguiente de 63 entradas |
| 1 a 4 | Puerto Viejo, Santa Bruma, Ciudad y Paso Norte |
| 5 a 7 | Aeródromo, base militar y búnker |
| P | Recorrer los 16 puntos de aparición propuestos |
| M pulsada | Consultar las rutas y las zonas de infectados |
| 8 y 9 | Acercar y alejar la cámara exterior |
| Esc | Salir |

La vista mantiene el plano isométrico de la isla de 8 × 8 km. Los sectores se montan en memoria para inspección. El archivo generado `user://Bahia.json` contiene parcelas, entradas, distribución, zonas y puntos propuestos. Los vehículos son decorativos. Las zonas y los puntos no generan infectados ni jugadores en red. El recorrido no usa el servidor, no cambia los datos de las partidas y no sustituye la escena principal.

## Comprobación

```sh
godot --headless --path . --fixed-fps 60 --script res://bahia/recorrido.gd -- --check
godot --headless --path . --script res://tests/isla_test.gd
godot --path . --script res://bahia/recorrido.gd -- --foto
```

El primer comando comprueba las siete posiciones de visita, la carga de 45 modelos, los accesos y el retorno de cada exterior. En 39 viviendas recorre desde el pasillo las cuatro estancias y regresa. El segundo comprueba la isla y los puentes. El tercero genera cuatro vistas de referencia en `user://BahiaInterior0.png` a `user://BahiaInterior3.png`. Para entrar directamente en la base, añade `-- --sector=6` al comando de recorrido normal.

## Recursos

El [inventario de fuentes](../models/bahia/sectores/fuentes.json) registra origen, licencia CC0 y SHA-256 de cada GLB de Mint y cada JPG de Poly Haven. Los nombres del campo model corresponden al archivo con extensión .glb. Godot extrae sus mapas de textura durante la importación. Los mapas PBR independientes incluyen color, normal OpenGL y oclusión, rugosidad y metalicidad. Mantén los originales al actualizar el inventario.

![Apartamento en Godot 4.6.3](../capturas/BahiaApartamento.png)
