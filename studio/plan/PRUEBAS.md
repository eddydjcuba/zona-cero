# Contrato de verificación

[Cola de trabajo](PLAN.md#cola) · [Reglas de cierre](../../CONTRIBUTING.md) · [Modelo de evidencia](../templates/EVIDENCE.md)

## Referencia

Se ejecutaron estos comandos sobre el código de la alfa en `a6c36deb133104fb2ecef0b5b13ad88807d2fe85`, Windows x64 y Godot `4.6.3.stable.official.7d41c59c4`. Los archivos nuevos del plan son documentación y coordinación. Este registro de referencia no cierra ninguna tarea. En otra instalación ajustar únicamente la ruta al ejecutable.

```powershell
$godot = "$env:LOCALAPPDATA\Godot463\Godot_v4.6.3-stable_win64_console.exe"
& $godot --version
& $godot --headless --path . --script res://tests/sim_test.gd
& $godot --headless --path . --script res://tests/net_test.gd
& $godot --headless --path . --script res://tests/capacity.gd
& $godot --headless --path . --script res://tests/audio_test.gd
& $godot --headless --path . --script res://tests/gait_test.gd
& $godot --headless --path . --script res://tests/high_detail_test.gd
```

| Estado de referencia | Resultado observado |
| --- | --- |
| PASS | Los seis scripts terminaron con código 0. Simulación 34, audio 70, marcha 246 y detalle humano 209 comprobaciones sin fallos. ENet con dos clientes locales, rechazo de identidad duplicada, daño, reconexión y reaparición. Capacidad 16/16, 816 estados recibidos en esa corrida. |
| FAIL | Ninguno en esas seis ejecuciones. |
| BLOCKED | Ninguno en esas seis ejecuciones. |
| NOT RUN | En esta referencia no se probó manualmente la partida, escucha, exportación, GPU, móvil, dos máquinas remotas ni los sistemas propuestos. |

En una copia recién clonada, importar primero con `& $godot --headless --path . --import`. Para ensayos con ventana, grabaciones y exportación consultar el [README](../../README.md). Usar perfiles y directorios de prueba, sin cargar la partida personal. La capacidad local breve no demuestra estabilidad de una sesión larga.

## Qué significa cada entrega

Todos los códigos del apartado «Entregar» de una ficha son obligatorios. Ejecutar también las regresiones afectadas. Los escenarios nuevos son trabajo pendiente de su tarea. No atribuirlos a un script existente si no contiene esa comprobación.

| Grupo | Evidencia requerida |
| --- | --- |
| SIM | Regla y límites en simulación reproducible. Éxito, repetición, cancelación y rechazo. Registrar semilla, tiempo, entrada y resultado. Partir de `tests/sim_test.gd`. |
| RED | Host dedicado, cliente A y cliente B independientes, más C si hay canal privado. Comprobar estado autorizado y recibido, entrada inválida, repetición, desconexión y reingreso. Partir de `tests/net_test.gd`. |
| DATOS | Copia sintética antes/después, conteo de IDs y cantidades, guardado, reinicio y recuperación. Si cambia el esquema, migrar y restaurar la versión anterior. |
| MAPA | Recorrido en ambos sentidos, coordenadas, colisión, tiro, interacción, navegación y techo. Repetir desde la cámara de un rival. |
| VISTA | Observar el escenario en juego, comparar imágenes o vídeo antes y después en Bajo y Ultra, misma resolución y cámara. `tests/graphics_test.gd` y `tests/route.gd` sirven de apoyo. |
| MOV | Ver apoyo, manos, giro e interrupciones. Repetir a diferentes tasas y usar `tests/gait_test.gd` y `tests/high_detail_test.gd` cuando se toque el personaje. |
| AUDIO | `tests/audio_test.gd` más escucha real pertinente, intensidad, dirección, repetición, silencio y vuelta de escena. El controlador Dummy no prueba audibilidad. |
| ACCESO | Teclado, ratón, foco, cancelación, duplicados, escala y alternativa al color. Hasta M14 documentar equivalencia táctil y simulación. Desde su integración exigir prueba física de las acciones móviles. |
| CARGA | Repetir la misma ruta con mismo equipo y carga. Registrar duración, muestras, percentiles 50/95/99, máximos y memoria. `tests/capacity.gd` solo comprueba conexiones locales y estados. |
| PAQUETE | Importar y exportar en copia limpia. Registrar versiones, identificador y huella de artefacto, contenidos y licencias. Probar instalación, actualización y cierre fuera del editor. |

## Barreras propuestas para beta

- Fijar equipos, perfil y resolución antes del ensayo. Registrar clientes reales y simulados aparte. Objetivo inicial PC de referencia en Alto a 1080p con percentil 95 de cuadro ≤ 16,7 ms. PC mínimo en Bajo a 720p y teléfonos designados ≤ 33,3 ms. Son objetivos sin medición todavía.
- Servidor con 16 conexiones a 30 Hz. Objetivo de percentil 95 del trabajo por paso ≤ 25 ms y 99 ≤ 33,3 ms, sin cola creciente. Medir con botín, horda y combate. Repetir con 100 ms de ida y vuelta y 2 % de pérdida controlada. Cero transacciones duplicadas.
- Tras calentamiento, comparar diez recorridos iguales y cinco regresos al menú. Investigar crecimiento de memoria superior al 10 % con igual contenido residente. Bloquear ante crecimiento sostenido sin estabilización. En móvil medir también temperatura y batería a los 30 min.
- Son críticos la pérdida o duplicación de datos, acceso indebido, cuelgues y exposición privada. Son graves los bloqueos del recorrido, ventaja injusta, acciones esenciales inaccesibles o salida imposible. Ambos impiden cerrar. Una incidencia menor solo se difiere si no contradice aceptación, queda documentada y tiene responsable.
- Ante un objetivo incumplido corregir o tramitar un cambio de alcance separado con justificación. No rebajar el umbral en el acta del ensayo fallido. No mezclar evidencia de versiones distintas.
