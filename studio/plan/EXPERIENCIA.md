# Contrato de interfaz, arte y sonido

[Plan](PLAN.md) · [Mundo](MUNDO.md) · [Pruebas](PRUEBAS.md)

## Dirección

La referencia de partida es la [captura de la alfa](../../capturas/Ultra.png). El cruce se reconoce por la carretera desgastada, la madera, los conos y el todoterreno claro. Mantener esa lectura desde la altura de juego. La aspiración es un valle abandonado recientemente, con señales de vida interrumpida. Todos los objetivos de esta guía se validan en el juego.

- **Un lugar cuenta una acción.** Sobre la mesa clínica, un cajón abierto, una venda y un envase usado explican qué pasó. Una lata apoyada junto al fogón da una pista de provisiones. Variar desgaste, orientación y agrupación con una razón. Evitar repetir el mismo montón en nueve esquinas.
- **Realismo a la escala de la cámara.** Verificar apoyo de pies y ruedas, manos sobre el arma, sombras de contacto, escala en metros y materiales coherentes en sol y sombra. Priorizar silueta reconocible en el encuadre completo antes de añadir detalle invisible.
- **La escena debe seguir siendo justa.** Al ocultar tejado se revela solo lo permitido. Las opciones bajas pueden reducir coste de follaje, reflejos y partículas, pero deben conservar la cobertura, la noche, la niebla relevante y las señales de peligro. Comparar las dos vistas de un duelo.
- **Recursos.** Crear material original o reutilizable con procedencia y licencia comprobadas. Registrar autor, origen, transformación, atribución, archivo editable, derivado y si se puede redistribuir. No copiar mapas, inventarios gráficos, sonidos, marcas o recursos distintivos de otro juego.

## Lenguaje de pantalla

Partir de las fuentes y colores de `hud.gd` y `menu.gd`. Anton para titulares cortos, Barlow Condensed para cifras y acciones. Marfil en panel carbón, naranja para la acción candidata, rojo con icono y texto para peligro. Un rombo y una tecla bastan para indicar la recogida. Reservar brillo animado para cambios significativos. Evitar paneles de cristal repetidos, gradientes decorativos y contornos de botín a distancia.

| Momento | Prioridad | Comportamiento exigido |
| --- | --- | --- |
| Desplazamiento | Lugar y amenazas | Centro libre. Estado vital a la izquierda, accesos abajo y arma a la derecha. Contraer información secundaria al quedar estable. |
| Cerca de objeto | Verbo, objeto y condición | Una sugerencia. Mostrar «Recoger agua» o «Mochila llena». Desaparece si pierde visión. |
| Inventario | Proximidad, manos, equipo y bolsa | Comparar peso actual y resultante. Mostrar cantidades, desgaste, protección y acciones aplicables. Aclarar si el otro jugador se adelantó. |
| Acción prolongada | Progreso y cancelación | El gesto y la barra siguen el tiempo del servidor. No anunciar curación antes de finalizar. |
| Herida o amenaza | Causa, gravedad y respuesta | Icono, cambio de ritmo y texto breve como «Sangrado · Necesitas una venda». Evitar cubrir la mira. |
| Muerte | Causa y siguiente decisión | Diferenciar reaparición de Survival y espera de ronda. Ocultar inventario ajeno y posición del atacante no detectado. |
| Desconexión | Qué sigue activo | Avisar si el cuerpo queda expuesto. Mostrar recuperación, reintento y salida. Desactivar acciones sin confirmar. |

## Un flujo de ejemplo

1. El jugador encuentra dos botellas. Seleccionar la accesible muestra una sola acción. Enviar intención y mostrar espera. Un mensaje repetido no reproduce otra recogida.
2. Abrir inventario, comparar cantidad y carga. Seleccionar dos unidades y elegir dividir. Al cancelar, conservar origen, cantidad, foco y desplazamiento.
3. Elegir soltar. Si el servidor rechaza por espacio ocupado, restaurar la selección con el motivo. Si el objeto ya cambió, refrescar sin seleccionar automáticamente otro.
4. Al equipar una prenda, actualizar torso, capacidad y peso juntos. Si faltan huecos al cambiarla, proponer descargarla o trasladarla entera. Nunca hacer desaparecer el contenido.
5. Cerrar el panel devuelve control sin disparo pendiente. Morir, abrir mapa, suspender o perder foco cancela arrastre y pulsaciones. El mundo en red sigue activo.

## PC y pantalla táctil

| Acción | PC | Objetivo táctil |
| --- | --- | --- |
| Mover, girar, disparar | WASD, ratón, clic | Dos áreas independientes y disparo explícito. Separar mirar de disparar. |
| Recoger, usar, vendar | E, acceso o acción elegida | Botón contextual con progreso y alternativa de cancelación. |
| Bolsa, arma, recarga | Acción asignable, 1–5 y R | Tocar origen y destino, selector de cantidad y botón de recarga. Ninguna acción exige arrastre preciso. |
| Mapa, grupo y chat | M, Tab y acción de chat | Botones identificables, pestañas y volver. El teclado virtual no cubre el campo activo. |
| Apuntar, conducir o nadar | Perfil de acción correspondiente | Cambiar contexto al entrar y al salir. Soltar cualquier contacto anterior. |

Probar a 1280 × 720, 1920 × 1080 y dos proporciones de teléfono en horizontal. Respetar márgenes del dispositivo. Buscar zonas táctiles de al menos 9 mm medidas en el terminal de prueba y documentar excepciones. Validar teclado, etiquetas largas, contraste, texto ampliado al 125 %, reducción de cámara y uso sin color o sin audio. Objetivos táctiles no equivalen a soporte Android ya verificado.

## Sonido como información de juego

- Partir de la síntesis de `sound.gd` y de eventos de `main.gd`. Para cada sonido indicar disparador, superficie, distancia, orientación, obstrucción, variantes, prioridad, canal, límite y causa de parada.
- Dar prioridad a herida, amenaza y disparo cercano. Después, pasos, recarga, interacción y ambiente. Atenuar ambiente durante un aviso sin ocultar pasos rivales. Separar voz de efectos y música. La voz se activa solo con permiso y gesto de emisión.
- Comparar madera, grava, asfalto y hierba andando y corriendo. Un paso corresponde al contacto del pie. Evitar repetición mecánica, doble evento de red y bucles al volver del menú. Alinear sonido, fogonazo, respuesta de cámara e impacto sin anticipar daño.
- Un subtítulo puede indicar «Pasos a la izquierda» cuando la señal es audible. No identificar un rival invisible, su distancia exacta o su inventario. Probar con cascos, altavoz de teléfono, volumen cero y bajo carga.
- Para aprobar, presentar capturas comparables a idéntica cámara, un vídeo del flujo con entrada visible y una prueba de escucha. La prueba de PCM por sí sola no acredita mezcla, dirección ni realismo.
