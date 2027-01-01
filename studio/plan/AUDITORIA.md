# Zona Cero · Auditoría de producción

Corte de main 06e00ca, 1 de enero de 2027. Cuatro actas verificadas sobre 68 tareas. ZC-05 en desarrollo. El estado vigente siempre se consulta en [la cola](https://github.com/eddydjcuba/zona-cero/blob/main/studio/plan/PLAN.md).

## Dirección gráfica

Usar el cruce Paso Norte como referencia de escala, luz, cobertura y desgaste. El objetivo es un survival original donde se entienda el riesgo de moverse entre cobertura, escuchar un disparo y registrar una casa. Mantener la vista isométrica como referencia para PvP. Probar primera persona en el mismo espacio antes de decidir si se permite cambiar en partida.

| Prioridad | Qué revisar en el juego | Cómo decidir |
| --- | --- | --- |
| Inmediata | Objetos superpuestos y apoyo sobre suelo de madera, asfalto y terreno | Comparar Bajo y Ultra a 7 y 14 de zoom. Una sola señal sobre el ejemplar correcto y ningún modelo residual tras recogerlo. |
| Alta | Los personajes de la alfa se ven descalzos y con una capa deportiva. El arma y las manos destacan más que las caras a distancia. | ZC-15 y ZC-25. Calzado, prendas y siluetas compatibles con el equipo, apoyo de pies y manos sin saltos. Grabar marcha, carrera, giro, vendaje, agachado y recarga en interior y exterior. |
| Alta | Los rivales pueden inferirse por la información de red y por efectos del otro lado de un muro | ZC-17 y ZC-37. Dos clientes separados, enemigo visible y oculto. Comparar render, paquetes, sonido, silueta y sombras. Los ajustes bajos no deben dar ventaja. |
| Alta | Vegetación, paredes, cristales, interiores y vehículos a escala de juego | ZC-16 a 19. Fotografiar el mismo recorrido al amanecer y con luz plana. Revisar repetición, contacto, proporciones y oclusión de cada acceso. Documentar origen y licencia antes de incorporar activos. |
| Comparación de cámaras | Mismo jugador en ventana, puerta, valla, coche y desnivel, con un rival en cobertura | Medir cuándo se ve el rival, cuándo puede disparar, desvío entre mira y cañón, clipping, coste de render y legibilidad. Si no hay paridad, separar reglas por servidor y mantener una sola perspectiva por partida competitiva. |

## Revisión de bases

- ZC-01 a 03 tienen actas. Mantener el selector compartido por HUD y servidor, las definiciones de catálogo y las pruebas gráficas. En la base la clave de suelo era posición y tipo. Eso fusiona dos fusiles coincidentes.
- ZC-04 separa datos privados. El escenario público sigue enviando posiciones. Perfil LAN, 16 clientes, 30 pasos y 15 envíos por segundo. La alfa usa 128 × 128 m. La isla de 8 × 8 km y 64 jugadores requiere pruebas independientes. Bahía sigue en el borrador #9.
- ZC-06 debe separar movimiento de solicitudes fiables. Hoy dos acciones del mismo paso se pueden sobrescribir. Medir 100 disputas y reintentos con pérdida de respuesta.
- ZC-07 debe evitar cortes incoherentes entre mapa y personajes. Ensayar corrupción, disco lleno, interrupción y restauración antes de habilitar inventario. El PR #10 es una vista preliminar.
- ZC-44 a 46 deben convertir los tiempos de carga en criterios reproducibles y distinguir ejecución del editor, paquete descargable e instalación limpia. No hay flujos automáticos de integración en .github/workflows. Añadir validación del plan, pruebas de simulación y red y revisión gráfica en equipo de referencia.
- Mantener README y RED sincronizados con los paquetes y la privacidad. La descripción anterior al protocolo 3 ya no representa la separación de destinatarios.
- Android requiere equipos físicos. Las cifras tomadas en Windows sobre Microsoft Basic Render Driver no representan una GPU de juego. Servidores públicos requieren completar las pruebas de transporte y operación.

## Seguimiento

ZC-05 se cerró en [0e611dd](actas/ZC-05.md). El mapa v2 conserva procedencia e identidad. El protocolo 4 separa datos personales. Los dos estuches de la prueba se apilan con un único indicador en Bajo y Ultra. Consultar la [cola única](PLAN.md#cola) para las 68 tareas. No se mantiene una segunda lista de estados.
