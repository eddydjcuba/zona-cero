# Bahía del Vigía · primer sector visible

**Prueba actual de la isla** · [Abrir el recorrido con 11 destinos, 44 lugares secundarios y 198 entradas](RECORRIDO.md). La ficha siguiente describe únicamente el piloto de costa B7.

Vista aislada de **B7, costa de Puerto Viejo**, dentro del marco de 8 × 8 km de la isla. La escena contiene 1 km² de relieve y suelo con colisión, una orilla al este y al sur, mar visual, tres tramos de acantilado fotogramétrico y seis grupos de pinos jóvenes. La costa conserva coordenadas globales: X 1.000–2.000 m y Z 6.000–7.000 m. La orilla corta el límite sur cerca de X 1.500 m; la continuidad con B8 tendrá que mantener ese punto.

Abrir `res://bahia/puerto_viejo_b7.tscn` desde Godot. WASD o flechas mueven la cámara; la rueda ajusta el zoom. Las capturas [general](../capturas/BahiaB7.png) y [acantilado](../capturas/BahiaB7Detalle.png) proceden del render Compatibility de Godot 4.6.3. Ejecutar `godot --headless --path . --script res://tests/bahia_sector_test.gd` para comprobar la escena y los lados tierra/mar.

Esta es la **primera pasada del sector**, dedicada a costa, escala y recursos de origen comprobado. No añade Puerto Viejo a la partida principal ni al servidor dedicado. El mar es visual: no hay natación, corriente ni colisión acuática. Los acantilados y árboles aún carecen de colisión propia y LOD; la malla de terreno sí tiene colisión. Faltan la ruta a pie, el pueblo, el puerto, accesos al agua, puntos de botín y pruebas en red. Nada de eso se declara terminado por esta captura.

La dirección pidió revisar un sector por vez y una isla rodeada de agua. Este piloto visual responde a esa prioridad sin cambiar el estado de ZC-03 en la cola. Antes de integrar mecánicas o abrir otra celda se debe terminar y revisar B7 con su contrato de mundo, red y pruebas.
