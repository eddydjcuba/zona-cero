# Zona Cero · Auditoría de preparación para beta

**Decisión de QA — mantener la prueba de Bahía en PC local. La beta compartida queda bloqueada.** Dos personas conectadas al servidor siguen entrando al escenario pequeño. El progreso visual y de inventario de Bahía aún no se comparte entre ellas. La primera meta de producto sigue siendo [ZC-46](M12.md#zc-46), Survival en Windows x64 sobre una red de confianza.

## Alcance de la revisión

Base `9a7f0c26eadd7b197eb7206891989b2908f20728` en `codex/bahia-puerto-viejo-b7`, con el árbol de integración de arrastre y visión en edición. Se inspeccionó el código y se ejecutaron ensayos independientes sin pantalla en Windows con Godot `4.6.3.stable.official.7d41c59c4`. Estas mediciones corresponden al árbol de trabajo. El candidato de distribución deberá repetirlas tras congelar su revisión. No se modifican la cola, las prioridades, los estados ni los prerequisitos.

- [Cola de producción](PLAN.md#cola) con 18 módulos y 68 tareas. ZC-01 y ZC-02 cerradas. [ZC-03](M01.md#zc-03) en LISTO, [issue 8](https://github.com/eddydjcuba/zona-cero/issues/8) abierto y sin responsable al consultar. Contar tareas cerradas como porcentaje jugable sería engañoso.
- [Excepción local de Bahía](BAHIA-SURVIVAL.md#prioridad-autorizada-por-dirección) para los pases de personajes, enemigos y posteriormente territorios y cajas. Los encargos de diseño se conservan como propuestas. Las decisiones de inventario local deben conciliarse con M03 antes de la versión compartida.
- La base remota `origin/main` consultada fue `855290f`. Otra rama de prototipo contiene cambios de interfaz. Cualquier prueba de una rama diferente requiere comprobar de nuevo la integración.

## Bloqueos por impacto

| Gravedad y responsable | Evidencia del árbol revisado | Resultado exigido antes de aceptar |
| --- | --- | --- |
| Crítico · red y privacidad | [network.gd](../../network.gd), `serve` instancia `Sim`. En `_advance` se comprime un estado completo común. [sim.gd](../../sim.gd), `PUBLIC` incluye salud, hambre, sed, suministros y arma de cada sesión. Ocultar píxeles deja esos datos en el cliente. | M02 y M10. Verificar el contenido recibido por A y B, incluyendo retroceso tras una esquina, tejado retirado y espectador. Solo el dueño conoce cantidades y salud exacta. Un participante oculto sale de la vista de red. Rechazar versiones incompatibles. |
| Crítico · datos | En [network.gd](../../network.gd) cada 240 pasos se solicita guardado. El temporal protege cada archivo por separado. El mapa y los personajes carecen de una confirmación común. La instantánea de Bahía añade campos que no forman parte del guardado de `Sim`. | ZC-04 a ZC-07. Ensayar pérdida de respuesta, repetición, desconexión, interrupción entre escrituras, corrupción, disco lleno y recuperación. Una transferencia confirmada debe sobrevivir al reinicio en un solo propietario. |
| Crítico · economía | [inventory_rules.gd](../../inventory_rules.gd) localiza por tipo y `ground_key` por coordenadas. [survival_local.gd](../../bahia/survival_local.gd) busca por tipo y clave. Dos fusiles iguales superpuestos pueden compartir referencia. Una pila por tipo impide mantener estados distintos del mismo objeto. | ZC-05, 06 y 08. Dos fusiles coincidentes con 4 y 0 balas conservan identidad tras reiniciar y reordenar. Dos jugadores disputan una unidad, solo uno la recibe. Repetir con pila llena, peso exacto, exceso de 1 g y estados incompatibles. |
| Grave · mundo compartido | [main.gd](../../main.gd) excluye la entrada local a Bahía al estar en línea. [survival_local.gd](../../bahia/survival_local.gd) depende de una isla física, una referencia humana y un foco. [world.gd](../../world.gd) alimenta la simulación del servidor actual. | Separar la geometría jugable de la cámara y la presentación. Validar en servidor sin ventana dos supervivientes distantes, activación simultánea de sus sectores y reunión sin reiniciar. Comparar colisiones, puertas, disparos, IA y recogida. |
| Grave · inventario entre modos | `network.gd:ACTIONS` no transporta arrastres, selección de ejemplar, giro o los diez accesos locales. [hud.gd](../../hud.gd) permite el panel en Bahía. M03 describe casillas sin giro y reserva Tab al marcador. El prototipo usa cuadrícula giratoria y Tab. | Dirección debe documentar qué interacción se mantiene. Usar la misma identidad y reglas en cliente y servidor, validación del destino y respuesta privada. Ensayar apertura durante disparo, pérdida de foco, muerte, cancelación, desconexión y acción alternativa sin arrastre. |
| Grave · vida y pérdida | [sim.gd](../../sim.gd) realiza una caída parcial en `_die`, con reposición general a 45 s y retirada de objetos soltados a 40 s. La aparición local repone equipo de inicio. Sin cadáver persistente con identidad, el intercambio de equipo entre vidas queda sin garantía. | M04. Probar una muerte con dos saqueadores, reserva de identidad por vida, desconexión en combate, reaparición y retirada del cuerpo. Comprobar en especial soltar la pistola inicial antes de cada muerte para medir acumulación. |
| Grave · instalación y procedencia | El árbol contiene recursos locales sin seguimiento. La edición local ajena de `bahia/puerto_viejo_b7.gd` carga `models/bahia/modular_wooden_pier/modular_wooden_pier_2k.gltf`. Esa referencia no estaba en el archivo de la base. `git ls-files` contaba 247 GLB, una cifra que no demuestra licencia o presencia en el paquete. | M12. Exportar desde clon limpio y fijar un manifiesto de cada dependencia, atribución, permiso de redistribución y archivo editable. Contrastar [fauna](../../models/fauna/README.md), [arte](BAHIA-ARTE.md), [licencias](../../PC/licencias/) y [exclusiones](../../export_presets.cfg). Mantener el cambio ajeno fuera de la entrega hasta verificarlo. |

## Qué falta para completar una expedición

| Orden de la cola | Base aprovechable | Escenario de aceptación pendiente |
| --- | --- | --- |
| [M01](M01.md) | Selección de proximidad y modelos de suelo. | ZC-03. En Paso Norte, comprobar los siete tipos a dos zooms en Bajo y Ultra. Diez entradas y salidas sin duplicar nodos, recogida a ambos lados del umbral, apoyo y sombras. Repetir en paquete exportado. Registrar la pistola soltada por separado. |
| [M02](M02.md) a [M04](M04.md) | ENet, movimientos locales, equipo y prendas de prueba. | Resolver los bloqueos anteriores antes de encadenar dos vidas persistentes. Equipar, retirar y transferir prendas conservando carga, aspecto e inventario. |
| [M05](M05.md) | Bahía mide 8 km de lado en la simulación y contiene interiores visitables. `supply` añade objetos directos. | Comparar dos rutas a la clínica. A pie, agachado y tumbado, comprobar cada esquina, ventana, transparencia y tejado con enemigo, objeto y disparo. Verificar cajas por nivel, agotamiento y ausencia de reposición ante observadores. |
| [M06](M06.md) | Hambre, sed, botiquín, manos ocupadas, sangrado y cojera visuales. | Demostrar heridas persistentes, tratamiento interrumpido sin doble consumo, exposición, conservación, enfermedad diferenciable, inconsciencia y rescate por otro jugador. |
| [M07](M07.md) | Tres armas de fuego con capacidades y tiempos, postura, trazas y efectos de sonido. | Completar melee, cargadores identificables, accesorios compatibles, recuperación y precisión. Repetir el duelo con cobertura baja a distintas tasas de imagen y verificar el mismo impacto en ambos clientes. |
| [M08](M08.md) | Siete tipos locales, once ataques y agrupación por ruido. [fauna_combat.gd](../../bahia/fauna_combat.gd) separa aviso y contacto. | Probar población por territorio, persecución entre sectores, ruido tras obstáculos, retorno y reposición. Los 22 bots locales y los ensayos de combate no acreditan un servidor poblado. Probar 20 nacimientos, despeje de 80 m y ausencia de aparición visible según el contrato de Bahía. |
| [M09](M09.md) | Entorno, agua y vegetación de presentación. | Completar una noche fuera de la ciudad con lluvia, abrigo, fuego, agua tratada y cocina. Validar fabricación, reparación y caza con consumo único de recursos. |
| [M10](M10.md) | Celdas de vegetación y carga de navegación alrededor de la acción. | Cruzar cien veces una frontera y registrar nodos, memoria, IA, bytes y disparos por jugador. Recorrer siete ubicaciones en ida y regreso. Repetir tras reinicio con equipo dejado en otra comarca. |
| [M11](M11.md) | Nombre y listado de jugadores. | Invitar, rechazar, salir, cambiar líder, limitar chat por alcance y grupo, bloquear, reconectar y comprobar que un tercero no recibe mensajes privados. |
| [M12](M12.md) | Perfiles gráficos, menú y preset Windows. | Probar la primera hora con usuarios externos, remapeo, escala, contraste, subtítulos, recuperación del foco y restauración del mundo y del paquete. |

## Límites medibles para la decisión en PC

Usar [PRUEBAS.md](PRUEBAS.md) y registrar commit, huella del paquete, datos iniciales, equipos, controladores, ruta, momento de la sesión y responsable de la revisión. Comparar cada equipo por separado.

1. **Acceso.** Cuatro de cinco personas nuevas recogen y se curan sin ayuda. Repetir a 1280 × 720 y 1920 × 1080, incluyendo muerte con panel abierto.
2. **Cliente.** Objetivos de cuadro p95 de 16,7 ms en Alto a 1080p y 33,3 ms en Bajo a 720p. Medir Bahía con sus 768 rayos de visibilidad al moverse, inventario 3D, aglomeración de criaturas y transiciones interior/exterior. Diez recorridos y cinco retornos al menú. Investigar crecimiento de memoria superior al 10 % con contenido comparable.
3. **Servidor.** A 30 Hz y 16 conexiones, objetivo de trabajo por paso p95 ≤ 25 ms y p99 ≤ 33,3 ms. Probar calma y combate, lluvia, horda, botín, 100 ms de ida y vuelta y 2 % de pérdida. Medir cola, bytes y duplicaciones.
4. **Operación.** Con dos PC, dos humanos como mínimo y 16 conexiones totales, ejecutar dos horas, intervalo vacío y reinicio. Recuperar una copia válida del mundo. Exigir cero caídas, duplicaciones, pérdidas, filtraciones y bloqueos de progreso. Conservar pruebas fallidas y repetición en la versión corregida.
5. **Producción.** La carpeta `.github` observada tiene plantillas y carece de flujos de comprobación. Se propone automatizar importación limpia, verificación del plan, pruebas sin pantalla y detección de errores de script aunque el proceso devuelva cero. Reservar revisión humana para imágenes, sonido, rendimiento físico y accesibilidad. Esta recomendación no modifica la cola.

## Después de la beta PC

- **[Battle Royale](M13.md).** [El diseño del modo](../BATTLE-ROYALE.md) especifica el ciclo. En las entradas de ejecución revisadas no se identificó una ronda integrada. Validar el segundo 119 y 120, altas tardías, 16 despliegues, círculo, daño de borde, ganador y dos reinicios sin transferir progresos a Survival.
- **[Android](M14.md).** Hay renderer móvil compatible y movimiento táctil parcial. El preset observado solo exporta Windows. Exigir instalación y actualización en dos teléfonos físicos, controles simultáneos, alternativa al arrastre, zonas seguras de pantalla, cinco interrupciones, batería y temperatura a 30 minutos y partida cruzada.
- **[Internet y voz](M15.md).** Conservar LAN de confianza hasta validar sesiones, límites, privacidad, moderación y voz opcional. Un servidor dedicado local no acredita preparación pública.
- **[Construcción](M16.md), [transporte](M17.md) y [agua](M18.md).** Planificar ahora los puntos compartidos de ocupación, inventario, daño, navegación y persistencia. Ensayar refugio y asalto, ocupantes y pérdida de carga, orillas y recuperación en el agua cuando llegue cada ficha. Estos hitos son posteriores a ZC-46.

## Registro de evidencia de esta auditoría

**PASS.** El verificador aceptó ZC-03. Se ejecutaron los siguientes scripts sin pantalla, cada uno en su proceso. Los resultados acreditan sus escenarios concretos.

| Scripts en `tests/` | Resultado observado |
| --- | --- |
| `sim_test.gd`, `catalog_test.gd`, `loot_controls_test.gd`, `loot_hud_test.gd` | 55, 57, 6 y 7 comprobaciones sin fallos respectivamente. |
| `bahia_transfer.gd`, `inventory_bahia.gd` | 28 comprobaciones de transferencia y prueba del visor superadas. El visor usa un doble de la simulación. |
| `fauna_combat_test.gd`, `sight_test.gd`, `bahia_posturas.gd` | 354, 41 y 23 comprobaciones sin fallos. Las comprobaciones gráficas adicionales quedan fuera del modo sin pantalla. |
| `net_test.gd`, `capacity.gd` | ENet superado. Capacidad en bucle local con 16 de 16 sesiones y 796 estados recibidos en una ventana de 3,5 s. Se ejecutó la simulación pequeña, sin población de Bahía. |

**FAIL.** Ninguno en los ensayos ejecutados. En revisión estática el estado común enviado a todos incumple la privacidad exigida por ZC-04. Tampoco existe equivalencia de escenario entre Bahía local y el servidor revisado.

**BLOCKED.** Aceptación ZC-46 por ausencia de candidato común, transacciones persistentes y pruebas completas de privacidad y recuperación. ZC-03 permanece sin acta de cierre.

**NOT RUN.** Esta auditoría no ejecutó la revisión visual VISTA, CARGA y PAQUETE de ZC-03, la partida manual, escucha, exportación limpia, restauración tras fallo, prueba de dos horas, Android, Battle Royale ni Internet. El informe no firma una revisión integrada final.

Reproducción desde la raíz con Python y Godot fijados en [el proyecto](../PROJECT.md).

```powershell
python studio/tools/comprobar_plan.py --tarea ZC-03
$godot = "$env:LOCALAPPDATA/Godot463/Godot_v4.6.3-stable_win64_console.exe"
foreach ($test in 'sim_test','catalog_test','loot_controls_test','loot_hud_test','bahia_transfer','fauna_combat_test','sight_test','inventory_bahia','capacity','net_test','bahia_posturas') {
    $log = & $godot --headless --path . --quit-after 1800 --script "res://tests/$test.gd" 2>&1
    $code = $LASTEXITCODE
    $log
    if ($code -ne 0 -or ($log -match 'SCRIPT ERROR|ERROR:|FAIL')) { throw "Revisar $test" }
}
```

Comprobar también la marca de finalización de cada script. El tope de fotogramas evita esperas indefinidas, pero alcanzarlo por sí solo no demuestra éxito.
