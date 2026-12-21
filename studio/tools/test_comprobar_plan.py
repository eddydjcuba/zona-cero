"""Ensayos en memoria de la secuencia de trabajo, sin tocar la cola del equipo."""

import unittest

from comprobar_plan import check_plan


def sample(closed=0):
    docs = {"PLAN.md": "# Plan\n\n## Cola\n\n| ID | Módulo | Tarea | Estado | Evidencia |\n"
            "| --- | --- | --- | --- | --- |\n", "M01.md": "# Prueba\n"}
    for i in range(1, 4):
        task = f"ZC-{i:02d}"
        state = "LISTO" if i == closed + 1 else "PENDIENTE"
        link = "—"
        if i <= closed:
            state = "CERRADO"
            path = f"actas/{task}.md"
            link = f"[Acta]({path})"
            docs[path] = (f"# Acta {task}\n- Commit `{'a'*40}`\n- PR de trabajo #1\n"
                          "- Resultado global PASS\n| SIM | esperado | observado | PASS | registro |\n")
        docs["PLAN.md"] += (f"| [{task}](M01.md#{task.lower()}) | M01 | Tarea | {state} | {link} |\n")
        docs["M01.md"] += (f"\n## {task}\n**Tarea** Requiere el cierre de [ZC-{i-1:02d}]\n"
                           "**Prueba de cierre.** Ensayo\n**Entregar.** SIM\n")
    return docs


class PlanTest(unittest.TestCase):
    def test_one_step_and_finish(self):
        for n in range(1, 4):
            result = check_plan(sample(n).__getitem__, base=sample(n-1)["PLAN.md"])
            self.assertEqual(result[2], (f"ZC-{n+1:02d}", "LISTO") if n < 3 else None)

    def test_no_skipping(self):
        with self.assertRaisesRegex(ValueError, "una tarea"):
            check_plan(sample(2).__getitem__, base=sample()["PLAN.md"])
        with self.assertRaisesRegex(ValueError, "fuera de turno"):
            check_plan(sample().__getitem__, "ZC-02")

    def test_gate(self):
        for previous, change in [("LISTO", "PENDIENTE"), ("PENDIENTE", "LISTO"),
                                 ("LISTO", "BLOQUEADO"), ("#zc-02", "#zc-01")]:
            docs = sample()
            docs["PLAN.md"] = docs["PLAN.md"].replace(previous, change, 1)
            with self.subTest(change=change), self.assertRaises(ValueError):
                check_plan(docs.__getitem__, "ZC-01")

    def test_closure_does_not_start_next_task(self):
        docs = sample(1)
        base = sample()["PLAN.md"]
        with self.assertRaisesRegex(ValueError, "bloqueo"):
            check_plan(docs.__getitem__, base=base.replace("LISTO", "BLOQUEADO"))
        docs["PLAN.md"] = docs["PLAN.md"].replace("LISTO", "EN_CURSO")
        with self.assertRaisesRegex(ValueError, "como LISTO"):
            check_plan(docs.__getitem__, base=base)

    def test_evidence(self):
        for previous, change in [("SIM", "RED"), ("PASS |", "FAIL |"), ("registro", "Pendiente")]:
            docs = sample(1)
            path = "actas/ZC-01.md"
            docs[path] = docs[path].replace(previous, change)
            with self.subTest(change=change), self.assertRaises(ValueError):
                check_plan(docs.__getitem__)


if __name__ == "__main__":
    unittest.main()
