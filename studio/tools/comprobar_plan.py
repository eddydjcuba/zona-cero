"""Valida la cola Markdown y las actas sin escribir ni acceder a la red."""

import argparse
import re
import subprocess
import sys
from pathlib import Path

PLAN = Path(__file__).resolve().parents[1] / "plan"
GROUPS = {"SIM", "RED", "DATOS", "MAPA", "VISTA", "MOV", "AUDIO", "ACCESO", "CARGA", "PAQUETE"}
ACTIVE = {"LISTO", "EN_CURSO", "REVISION", "BLOQUEADO"}
LINK = re.compile(r"\[(ZC-\d{2})\]\((M\d{2})\.md#(zc-\d{2})\)")


def cells(line):
    return [part.strip() for part in line.strip().strip("|").split("|")]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def check_record(task, text, expected):
    require(text.startswith(f"# Acta {task}\n"), f"{task} no coincide con su acta")
    for pattern in (r"- Commit `[0-9a-f]{40}`", r"- PR de trabajo #[1-9]\d*",
                    r"- Resultado global PASS"):
        require(re.search("^" + pattern + "$", text, re.M), f"{task} acta incompleta")
    passed = set()
    for line in text.splitlines():
        fields = cells(line)
        if fields[0] not in GROUPS:
            continue
        require(len(fields) == 5 and fields[3] == "PASS"
                and all(field.lower() not in {"", "—", "pendiente", "-"} for field in fields),
                f"{task} prueba sin aprobar o sin evidencia en {fields[0]}")
        passed.add(fields[0])
    missing = expected - passed
    require(not missing, f"{task} faltan pruebas {sorted(missing)}")


def rows(text):
    queue = text.split("\n## Cola\n")
    require(len(queue) == 2, "Falta la sección única de cola")
    table = [cells(line) for line in queue[1].splitlines() if line.startswith("|")]
    require(len(table) > 2 and table[0][-2:] == ["Estado", "Evidencia"], "Cola vacía o inválida")
    return table[2:]


def check_plan(read, requested=None, base=None):
    table = rows(read("PLAN.md"))
    current = None
    modules = {}
    for number, row in enumerate(table, 1):
        task = f"ZC-{number:02d}"
        require(len(row) == 5, f"{task} requiere cinco columnas")
        link, module, title, state, record = row
        match = LINK.fullmatch(link)
        require(match and match.groups() == (task, module, task.lower()),
                f"Orden o enlace incorrecto en {task}")
        if module not in modules:
            require(module == f"M{len(modules)+1:02d}", f"{task} módulo fuera de orden")
            modules[module] = read(module + ".md")
        require(module == next(reversed(modules)), f"{task} vuelve a un módulo anterior")
        parts = modules[module].split(f"\n## {task}\n")
        require(len(parts) == 2, f"{task} ficha ausente o repetida")
        contract = parts[1].split("\n## ", 1)[0]
        require(f"**{title}**" in contract and "**Prueba de cierre.**" in contract
                and "**Entregar.**" in contract, f"{task} contrato incompleto")
        if number > 1:
            require(f"Requiere el cierre de [ZC-{number-1:02d}]" in contract,
                    f"{task} dependencia incorrecta")
        evidence = contract.split("**Entregar.**", 1)[1].splitlines()[0]
        groups = GROUPS.intersection(re.findall(r"\b[A-Z]+\b", evidence))
        require(groups, f"{task} sin grupos de prueba")

        if state == "CERRADO":
            require(current is None, f"{task} se cerró antes de su dependencia")
            path = f"actas/{task}.md"
            require(record == f"[Acta]({path})", f"{task} cierre sin acta")
            check_record(task, read(path), groups)
        else:
            require(record == "—", f"{task} tiene acta sin estar cerrado")
            if current is None:
                require(state in ACTIVE, f"{task} debe ser la única fila habilitada")
                current = (task, state)
            else:
                require(state == "PENDIENTE", f"{task} adelantada, primero {current[0]}")

    headings = [h for doc in modules.values() for h in re.findall(r"^## (ZC-\d+)$", doc, re.M)]
    require(headings == [f"ZC-{i+1:02d}" for i in range(len(table))],
            "Las fichas y la cola no coinciden")
    if requested:
        require(current and current[0] == requested,
                f"{requested} fuera de turno. Actual {current}")
        require(current[1] != "BLOQUEADO", f"{requested} bloqueada. Resolver la causa primero")
    if base is not None:
        before = rows(base)
        require(len(before) == len(table), "Revisar un cambio de alcance por separado")
        advances = 0
        for old, new in zip(before, table):
            require(len(old) == 5, "Fila inválida en el plan base")
            require(old[:3] == new[:3], "Cambio de orden o contrato en un PR de trabajo")
            if old[3] == "CERRADO":
                require(old == new, "Se modificó una fila cerrada")
            elif new[3] == "CERRADO":
                advances += 1
                require(old[3] != "BLOQUEADO", "Primero debe resolverse el bloqueo")
        require(advances <= 1, "Solo se puede cerrar una tarea por cambio")
        if advances and current:
            require(current[1] == "LISTO", "El cierre solo habilita la siguiente tarea como LISTO")
    return len(modules), len(table), current


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tarea", help="Comprobar que este ID está en turno")
    parser.add_argument("--base", help="Comparar el avance con una referencia local, por ejemplo origin/main")
    args = parser.parse_args()
    try:
        base = None
        if args.base:
            base = subprocess.check_output(
                ["git", "show", "--end-of-options", args.base + ":studio/plan/PLAN.md"],
                cwd=PLAN, encoding="utf-8")
        count, total, current = check_plan(
            lambda name: (PLAN / name).read_text(encoding="utf-8"), args.tarea, base)
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        print(f"ERROR · {error}", file=sys.stderr)
        return 1
    status = " · ".join(current) if current else "Todo cerrado"
    print(f"OK · {count} módulos · {total} tareas · {status}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
