# Contrato del valle

[Bahía del Vigía, mapa objetivo de 8 × 8 km](BAHIA-DEL-VIGIA.md) · [Arte descargado y candidatos](BAHIA-ARTE.md)

[Plan](PLAN.md) · [Primera expedición](M05.md) · [Expansión](M10.md) · [Red](RED.md)

**Base de la alfa actual.** `world.gd` usa metros en el plano X,Y de la simulación. En `arena.gd` se representan en X,Z. La cuadrícula siguiente representa los centros de los nueve lugares actuales en 128 × 128 m. Es el área piloto y no la geografía definitiva de Bahía del Vigía. No representa carreteras transitables ni certifica colisiones. El norte del mapa aquí es Y decreciente, con cámara oblicua en juego.

```text
Aserradero (22,22)       La Clínica (66,19)      El Arsenal (108,22)
El Depósito (21,66)      Paso Norte (64,64)      Estación 9 (106,63)
Refugio Sur (25,106)     Antena (64,108)         Cantera (107,107)
```

[Vista de referencia de Paso Norte](../../capturas/Ultra.png) · [La Clínica en la alfa](../../capturas/Clinica.png)

## Piloto de Survival

**Pregunta de diseño.** ¿Cruzas la carretera por la ruta más corta mientras otro registra el coche o gastas aguante rodeando las vallas para alcanzar la clínica sin ser visto?

1. **Cruce.** Identificar la fachada rotulada, el vehículo claro y las cajas. Permitir elegir entre provisión inmediata expuesta y una búsqueda más lenta a cubierto. Separar el regalo de entrenamiento de la colocación real de Survival.
2. **Trayecto directo.** Seguir la vía central desde Paso Norte hacia Y decreciente. Alternar un tramo abierto con interrupciones de tiro. Evitar que un único defensor vea las dos puertas de la clínica y el cruce.
3. **Desvío.** Ensayar un camino lateral por el oeste entre arbolado, vallados y la trasera de la clínica. Aumentar recorrido y oportunidades de escuchar al enemigo. Comprobar transitabilidad real antes de fijar hitos. Una copa de árbol por sí sola no bloquea disparos.
4. **Destino.** Distinguir recepción, almacenaje y salida de servicio por función. Distribuir una oportunidad de cura expuesta y otra de menor rendimiento. Evitar los callejones sin salida causados por mobiliario, cadáveres o techos.
5. **Retirada.** Volver por un acceso diferente con una mochila a media carga. Probar perseguidor, puerta ocupada y retirada con poca salud. Repetir invirtiendo atacante y defensor.

La distancia entre centros ronda 45 m. Es una referencia geométrica. Cronometrar por separado las rutas reales con el mismo equipo y semilla. Ensayar que el desvío tarde entre 1,2 y 1,8 veces lo que tarda el cruce y reduzca el tiempo bajo tiro desde la posición defensiva. Si no hay diferencia medible, revisar cobertura antes de añadir adornos.

## Fichas de los siete lugares siguientes

Orden de trabajo de ZC-38. Cada fila requiere el recorrido de aceptación antes de iniciar otra. Son destinos previstos para diferenciar las localizaciones, no una descripción de contenido terminado.

| Lugar | Hito y propósito | Botín principal y carencia | Tensión y retirada |
| --- | --- | --- | --- |
| 1 · Aserradero | Montones de troncos, taller y patio de corte | Herramientas, madera, apenas curas | Líneas entre pilas. Salir por monte o vía de carga. |
| 2 · El Depósito | Nave de suministros con muelle de carga | Envases, alimento, poca munición | Callejón de palés ruidoso. Corredor exterior o portón lateral. |
| 3 · Refugio Sur | Comedor y literas | Textil, alimento, ropa usada | Entradas estrechas. Sendero de huertos o salida de servicio. |
| 4 · Estación 9 | Marquesina, surtidor y taller | Repuestos y recipientes. Combustible útil al activar vehículos. | Patio visible desde la carretera. Zanja lateral o taller. |
| 5 · Antena | Mástil y caseta de mantenimiento | Herramientas y abrigo, poca agua | Buena orientación, mala ocultación. Senderos opuestos. |
| 6 · Cantera | Material de extracción y roca cortada | Materiales y herramientas pesadas | El ruido delata el movimiento. Rampa o vía perimetral. |
| 7 · El Arsenal | Control de acceso y depósito restringido | Munición y piezas, pocas provisiones | Riesgo alto y patrullas. Dos entradas separadas y salida trasera. |

No introducir botín sin uso disponible en el módulo actual. Reservar puntos futuros vacíos. Como mínimo dos lugares distintos deben poder resolver cada necesidad vital. Un destino de alto riesgo mejora opciones sin ser una visita obligatoria.

## Ficha exigida a cada elemento

- **Ubicación.** Sector, lugar, ID estable, plano, punto de apoyo, orientación, altura, dimensiones y material de pisada. Referenciar fuente y licencia del modelo.
- **Comportamiento.** Decoración, cobertura, obstáculo móvil, puerta, recipiente o suministro. Declarar por separado paso, tiro, visión, sonido y navegación. La colisión lógica debe estar en el mundo del servidor.
- **Interacción.** Distancia, lado utilizable, visibilidad, ocupación, efecto al usarlo, rechazo, cambio de propietario y persistencia. Una mesa necesita apoyo válido y espacio de acceso. No colocar objetos inalcanzables dentro de otra malla.
- **Reproducción.** Semilla, fotos desde juego y mapa, nivel de detalle Bajo/Ultra, ruta de llegada, estado después de abrir, saquear, salir del sector, volver y reiniciar.

## Generación y retirada

| Sistema | Regla objetivo | Si no hay destino válido |
| --- | --- | --- |
| Nacimiento | Suelo libre con salida, distancia a peligros y nacimientos recientes, sin línea inmediata de un rival. Reservar espacio en servidor. | Esperar y volver a evaluar. Nunca enviar a la coordenada cero por defecto. |
| Botín | Punto por actividad, peso por familia, resultado vacío, cuota de sector y reloj del servidor. | Mantener el punto vacío. No llenar una habitación mientras alguien la observa. |
| Cadáver | Conservar inventario y posición válida sin bloquear el paso. | Elegir apoyo próximo, trazable y del mismo lado de la barrera. |
| Infectados y fauna | Cuota, acceso navegable, distancia y ocultación. Una horda entra por caminos posibles. | Retrasar la incorporación y registrar saturación. |
| Construcción | Excluir accesos, orillas críticas, nacimientos y rutas esenciales. | Rechazar sin cobrar materiales. |

**Ejemplo para probar la economía.** Una mesa clínica con peso 5 vacío, 3 venda y 2 agua representa 50 %, 30 % y 20 % antes de cuotas. Con 1.000 sorteos independientes de semilla registrada, investigar desviaciones superiores a cinco puntos porcentuales. Hacer otra serie con cuota agotada y exigir cero emisiones prohibidas. Esta tabla no fija probabilidades definitivas.

## Aceptación espacial

- Un propietario de escena a la vez. Antes de modificar un generador o un archivo Blender, reservar sus derivados y guardar referencia. No regenerar el conjunto del valle por un solo artículo.
- Recorrer con A y B ambas rutas en ambos sentidos. Registrar tiempos, exposición, decisiones de saqueo, rutas de huida y atascos de IA. Repetir con puerta cerrada, cuerpo caído y diferentes niveles gráficos. Corregir cualquier disparo o recogida a través de una superficie sólida.
- En expansión, probar un borde de sector antes de crear otro. Conservar IDs y guardados. Verificar disparos, sonido, persecución y vehículos al cruzarlo. Descargar arte distante no elimina un objeto persistente.
- En agua primero se valida nadar, salir y recuperar una mochila. Después se prueban muelles, lanchas y varadas. Los jugadores sin transporte conservan una ruta practicable.
- Entrenamiento conserva casos estables. Battle Royale usa zonas y reposición propias en el mismo trazado. Una ronda jamás modifica suministros o construcciones de Survival.
