# Zona Cero 1.5

Para desarrollar, seguir el [plan por módulos](plan/PLAN.md), el [contrato de equipo](../CONTRIBUTING.md) y la [matriz de pruebas](plan/PRUEBAS.md). Esta ficha describe la alfa de partida. El reparto histórico de la versión 1.5 no reserva archivos para trabajos futuros.

- Los cuatro perfiles usan models/adult_*.glb para jugadores y models/civil_*.glb para bots. Un rig directo de 53 huesos mueve cuerpo, cabeza y dedos. wardrobe.gd admite cinco regiones por cuerpo. player_actions.gd responde a las acciones aceptadas. El chaleco independiente sigue al pecho según el campo armor. El inventario de ropa queda pendiente. Pruebas adicionales en tests/high_detail_test.gd, tests/cast.gd y tests/route.gd -- --carrier --ultra --personaje=vera.
- Motor Godot 4.6.3 estable, GDScript, renderizador Compatibility con cámara 3D ortográfica e interfaz 2D. Entrada main.tscn en la raíz. Primero Windows x64, interfaz escalable para móvil.
- Servidor dedicado ENet con autoridad en el servidor, puerto UDP 27740. Mapa compartido de 128 x 128 metros. La partida continúa sin clientes. Entrenamiento sin red.
- Ejecutar godot --headless --path . -- --server y abrir godot --path . en dos ventanas. Probar saqueo, combate, desconexión y reaparición.
- Pruebas con godot --headless --path . --script res://tests/sim_test.gd más tests/net_test.gd, tests/capacity.gd y tests/play.gd (este último con ventana). Exportación Windows Desktop.
- Arte original de portada generado, escenario en Blender y Godot, texturas CC0 de Poly Haven y fuentes OFL.
- Pruebas adicionales con godot --headless --script tests/audio_test.gd y tests/gait_test.gd. Con ventana, godot --audio-driver Dummy --script tests/graphics_test.gd. Para grabar el recorrido de prueba en Ultra, godot --fixed-fps 30 --write-movie "$env:TEMP\zona12.avi" --script tests/route.gd -- --movie --ultra.
- Coordinación: simulación y sus pruebas a cargo de gameplay, red y su prueba a cargo de network. Integración, mapa, gráficos, controles y lanzamiento a cargo del coordinador. Revisión independiente realizada por el perfil qa-tester.


- La prueba gráfica fija un área de 1440 × 810 para disponer de una referencia común en monitores de orientación diferente. Ejecutar godot --audio-driver Dummy --script tests/route.gd -- --detail --ultra para las nueve vistas del entorno. Definir ZC_MOVIE_FRAMES con una carpeta de salida existente solo para guardar los fotogramas completos al grabar con --movie.
