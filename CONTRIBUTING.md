# Cómo trabajar en Zona Cero

Acuerdo de producción para colaboradores humanos y asistentes de IA. [Abrir la cola](studio/plan/PLAN.md#cola) · [Configuración real](studio/PROJECT.md) · [Pruebas](studio/plan/PRUEBAS.md) · [Coordinación del estudio](studio/COORDINATION.md)

## Una sola tarea

1. Lee `AGENTS.md`, este acuerdo y la primera fila sin cerrar de la cola en `main`. Abre su ficha y las reglas que cita. El orden es global para el proyecto. Aunque el especialista de otro módulo esté libre, no comienza una tarea posterior.
2. Comprueba la revisión y los archivos locales. Conserva trabajo ajeno. Desde la raíz ejecuta `python studio/tools/comprobar_plan.py` con Python 3.10 o posterior. Para verificar una solicitud concreta usa, por ejemplo, `python studio/tools/comprobar_plan.py --tarea ZC-01`. Sustituye el ID por el que quieras comprobar.
3. Busca el [issue de trabajo](https://github.com/eddydjcuba/zona-cero/issues) por ID. Si falta, coordinación abre **solo** el habilitado. El primer responsable se asigna ahí, anota revisión base, objetivo, exclusiones, pruebas y archivos reservados. Otra persona o IA se suma mediante una subtarea del mismo ID con archivos disjuntos. Evitar dos ramas que modifiquen la misma escena, modelo o script de integración.
4. Crear rama desde `main` actualizada, por ejemplo `zc-01/seleccion-recogida`. Proponer el resultado visible, rutas reales y plan de prueba antes de editar. Cualquier ruta futura es una propuesta hasta inspeccionar el repositorio. Si la ficha exige una mecánica que aún no existe, parar y aclarar la dependencia.
5. Hacer un cambio acotado, con pruebas positivas, doble acción, cancelación, fallo y regresión. Abrir PR de trabajo identificado por ID. Enlazar el issue con `Refs #N` para mantenerlo abierto mientras falte verificar. Revisión por alguien distinto al autor cuando esté disponible. El revisor comprueba la revisión integrada, incluyendo el comportamiento observable.

## Cómo se cierra

| Estado de la fila | Significado |
| --- | --- |
| PENDIENTE | Todavía depende de la anterior. No reservar archivos, abrir desarrollo ni integrar trabajo. |
| LISTO | Única tarea disponible para asignar. Antes de empezar, comprobar que nadie la haya reservado en el issue. |
| EN_CURSO | La persona integradora coordina el trabajo. La titularidad y los archivos se detallan en el issue. |
| REVISION | Solo se permiten comprobaciones, correcciones y preparación de evidencias para esta tarea. |
| BLOQUEADO | Documentar causa, responsable y ensayo que permite desbloquear. Solo se trabaja en resolver ese bloqueo. |
| CERRADO | Cambios integrados, pruebas exigidas superadas y acta verificada enlazada. |

Coordinación mantiene la fila activa y el issue al día. Si discrepan, resolver primero la discrepancia. La tabla de `main` decide qué ID se puede trabajar. Un PR de código integrado o una casilla marcada en GitHub no liberan el ID siguiente.

1. Verificar el commit integrado. Repetir todo ensayo afectado si cambia el código. Consolidar evidencia en `studio/plan/actas/ZC-NN.md` usando el [modelo de cierre](studio/templates/CIERRE.md). Para cada grupo exigido indicar escenario, entorno, comandos, resultado real y evidencia reproducible. Un grupo obligatorio con FAIL, BLOCKED o NOT RUN mantiene la tarea abierta.
2. En un único PR de cierre documental, añadir el acta, cambiar la fila a `CERRADO`, sustituir el guion por `[Acta](actas/ZC-NN.md)` y cambiar **exclusivamente** la siguiente de `PENDIENTE` a `LISTO`. Si termina el plan, dejar todas cerradas. Ejecutar el verificador. El revisor contrasta el acta con el commit y la prueba antes de aceptar.
3. Tras integrar el cierre en `main`, cerrar el issue y crear el siguiente. No empezar el punto nuevo en el mismo PR. Si el código integrado falla, corregir en el mismo ID o revertir con revisión y restauración de datos probada.

El verificador local revisa orden, fichas y formato de actas. No comprueba que un vídeo sea auténtico, no sustituye al revisor ni configura protecciones de rama. No se aprueba un candidato a beta con autorrevisión solamente.

En los PR de trabajo y cierre, actualizar la referencia local de `main` con `git fetch origin main` y ejecutar también `python studio/tools/comprobar_plan.py --base origin/main`. Así se detectan saltos de varias filas, alteraciones de cierres anteriores y cambios de orden. Este modo de comparación se aplica una vez que el plan ya existe en la rama base. Un cambio del plan propiamente dicho se revisa por separado.

## Cambios y bloqueos

- Dentro de la tarea activa, resolver lo más pequeño primero. Solo paralelizar lectura, diseño, pruebas y cambios con propietarios disjuntos **del mismo ID**. Un propietario por binario y sus derivados. Quien integra coordina contratos, escenas y archivos comunes.
- Si falla una entrega previa, bloquear el punto activo y corregir la regresión como dependencia de ese punto. Enlazar el ID previo y repetir sus pruebas. No borrar el acta histórica. Si cambia el objetivo o el orden, hacerlo por PR de planificación antes de implementar, con motivo, riesgos, criterio sustituto y aprobación de la dirección del proyecto.
- Registrar ideas futuras sin abrir trabajo adelantado. No mezclar una revisión de reglas con una bajada de exigencia para cerrar la propia tarea. Documentar toda excepción acordada.
- Al ceder el puesto, dejar en el issue el hash, rama, avance, pruebas, archivos reservados, decisión pendiente y siguiente paso. Una IA nueva debe poder continuar leyendo solo el repositorio y el issue. No atribuir resultados a un agente que no haya revisado la versión indicada.

## Contratos permanentes

- Servidor dueño de acciones y recursos. PC y Android comparten reglas. Mantener entrenamiento, Survival y rondas separados. Consultar [red y datos](studio/plan/RED.md) antes de cambiar mensajes o guardados.
- Consultar [mundo](studio/plan/MUNDO.md) para cada punto físico y [experiencia](studio/plan/EXPERIENCIA.md) para cada acción visible o audible. Conservar el flujo de Godot y Blender. No sustituir assets sin verificar licencia, escala y referencias.
- No incluir archivos de usuario, secretos, claves de firma, registros privados, binarios exportados o recursos sin permiso. Comprobar el diff y la lista de archivos preparados. Para cambios de datos probar restauración antes de migrar una partida.
- No cambiar ajustes del repositorio, desplegar, publicar builds ni activar servicios por el hecho de completar una tarea. Son decisiones aparte.
