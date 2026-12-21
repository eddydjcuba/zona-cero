## Tarea y autorización

- ID, vínculo a su contrato e issue relacionado mediante `Refs #N`
- Tipo de cambio (trabajo, corrección, cierre documental o planificación)
- Resultado observable y exclusiones
- Archivos cambiados y motivo de cada grupo

## Comprobación

- [ ] Coincide con [el orden de trabajo](https://github.com/eddydjcuba/zona-cero/blob/main/studio/plan/PLAN.md#cola) o es un cambio de planificación explícito.
- [ ] `python studio/tools/comprobar_plan.py` termina correctamente.
- [ ] En trabajo o cierre comprobé el avance con `python studio/tools/comprobar_plan.py --base origin/main` contra la base actualizada.
- [ ] Revisé el diff, propiedad de binarios, licencias y ausencia de secretos.
- [ ] No se inicia la siguiente tarea en este PR.
- Commit comprobado, entorno, comandos y evidencia de éxito, repetición, cancelación y fallo
- PASS
- FAIL
- BLOCKED
- NOT RUN
- Servidor, cliente y observador. Restauración de datos y equivalencia táctil cuando correspondan.
- Revisor o autorrevisión declarada, riesgos y reversión

En un cierre, enlazar el acta y comprobar que solo avanza una fila. [Acuerdo del equipo](https://github.com/eddydjcuba/zona-cero/blob/main/CONTRIBUTING.md).
