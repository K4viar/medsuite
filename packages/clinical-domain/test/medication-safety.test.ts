import { expect, test } from "bun:test";
import { evaluateManualPrescriptionSafety } from "../src/medication-safety";

const evaluate = (
  proposed: string[],
  active: string[] = [],
  egfr?: number,
  allergies: string[] = [],
) =>
  evaluateManualPrescriptionSafety(
    proposed.map((name) => ({ name })),
    {
      activeMedications: active.map((name) => ({ name })),
      activeAllergies: allergies.map((substance) => ({ substance })),
      ...(egfr !== undefined && { egfrMlMin173m2: egfr }),
    },
  );

test("prescription interaction rules cover active and co-prescribed medications", () => {
  for (const drug of ["Marevan", "Xarelto", "Eliquis", "Pradaxa", "Lixiana", "heparina"]) {
    expect(evaluate(["ibuprofeno"], [drug])).toContainEqual(
      expect.objectContaining({
        code: "bleeding_interaction",
        severity: "blocking",
        reference: expect.any(String),
      }),
    );
    expect(evaluate([drug, "AAS"])).toContainEqual(
      expect.objectContaining({
        code: "antiplatelet_anticoagulant",
        severity: "warning",
        reference: expect.any(String),
      }),
    );
  }
  for (const [proposed, active, code, severity] of [
    [["Cipro"], ["tizanidine"], "ciprofloxacin_tizanidine", "blocking"],
    [["Sirdalud", "ciprofloxacino"], [], "ciprofloxacin_tizanidine", "blocking"],
    [["nitroglycerin"], ["sildenafil"], "nitrate_pde5", "blocking"],
    [["Nitrostat"], ["Levitra"], "nitrate_pde5", "blocking"],
    [["Tridil"], ["tadalafila"], "nitrate_pde5", "blocking"],
    [["heparin"], ["ibuprofen"], "bleeding_interaction", "blocking"],
    [["Advil"], ["Xarelto"], "bleeding_interaction", "blocking"],
    [["amiodarone"], ["ondansetron"], "qt_interaction", "blocking"],
    [["tadalafila"], ["Isordil"], "nitrate_pde5", "blocking"],
    [["amiodarona", "ondansetrona"], [], "qt_interaction", "blocking"],
    [["haloperidol"], ["levofloxacino"], "qt_interaction", "warning"],
    [["fluconazol"], ["varfarina"], "anticoagulant_exposure", "warning"],
    [["rivaroxabana", "cetoconazol"], [], "anticoagulant_exposure", "blocking"],
    [["espironolactona"], ["losartana"], "hyperkalemia_interaction", "warning"],
    [["ibuprofeno"], ["losartana", "hidroclorotiazida"], "triple_whammy", "warning"],
    [["Advil"], ["Cozaar", "furosemida"], "triple_whammy", "warning"],
    [["diclofenaco", "ibuprofeno"], [], "duplicate_nsaid", "blocking"],
    [["alprazolam", "Rivotril"], [], "duplicate_benzodiazepine", "warning"],
  ] as const)
    expect(evaluate([...proposed], [...active])).toContainEqual(
      expect.objectContaining({
        code,
        severity,
        reference: expect.stringMatching(/^https:\/\//),
      }),
    );
  expect(evaluate(["ibuprofeno"], ["enalapril"]).some(({ code }) => code === "triple_whammy")).toBe(
    false,
  );
  expect(evaluate(["cetoconazol creme"], ["rivaroxabana"])).toEqual([]);
  const active = { activeMedications: [{ name: "haloperidol" }], activeAllergies: [] };
  expect(
    evaluateManualPrescriptionSafety([{ name: "ciprofloxacino", route: "oftálmica" }], active),
  ).toEqual([]);
  expect(
    evaluateManualPrescriptionSafety([{ name: "ciprofloxacino", route: "oral" }], active),
  ).toContainEqual(expect.objectContaining({ code: "qt_interaction", severity: "blocking" }));
  expect(evaluate(["claritromicina"], ["apixabana"])).toEqual([]);
  expect(evaluate(["miconazol gel oral"], ["varfarina"])).toContainEqual(
    expect.objectContaining({ code: "anticoagulant_exposure", severity: "warning" }),
  );
  expect(evaluate(["diclofenaco + ibuprofeno"])).toContainEqual(
    expect.objectContaining({ code: "duplicate_nsaid", severity: "blocking" }),
  );
  expect(evaluate(["nitrato de miconazol creme"], ["tadalafila"])).toEqual([]);
  expect(evaluate(["claritromicina"], ["heparina"])).toEqual([]);
  expect(evaluate(["paracetamol"], ["ibuprofeno", "rivaroxabana"])).toEqual([]);
});

test("only documented eGFR below 30 and recorded beta-lactam cross-allergy block these prescriptions", () => {
  expect(evaluate(["Glifage XR"], [], 29.99)).toContainEqual(
    expect.objectContaining({
      code: "metformin_egfr",
      severity: "blocking",
    }),
  );
  expect(evaluate(["metformin"], [], 29)).toContainEqual(
    expect.objectContaining({ code: "metformin_egfr", severity: "blocking" }),
  );
  expect(evaluate(["metformina"], [], 30)).toEqual([]);
  expect(evaluate(["metformina"])).toEqual([]);
  expect(evaluate(["cefalexina"], [], undefined, ["amoxicilina"])).toContainEqual(
    expect.objectContaining({
      code: "cross_reactive_allergy",
      severity: "blocking",
    }),
  );
  expect(evaluate(["Amoxil"], [], undefined, ["penicilina"])).toContainEqual(
    expect.objectContaining({ code: "cross_reactive_allergy", severity: "blocking" }),
  );
});

test("uma alergia ao princípio ativo ou à marca bloqueia a receita manual", () => {
  for (const [proposed, allergy] of [
    ["dipirona", "Novalgina"],
    ["Novalgina 1 g", "dipirona"],
    ["dipirona + cafeína", "Novalgina"],
    ["Tylenol", "paracetamol"],
    ["Amoxil", "amoxicilina"],
  ]) {
    expect(evaluate([proposed!], [], undefined, [allergy!])).toContainEqual(
      expect.objectContaining({ code: "allergy", severity: "blocking" }),
    );
  }
  expect(evaluate(["paracetamol"], [], undefined, ["Novalgina"])).toEqual([]);
  expect(evaluate(["ciprofloxacino colírio"], ["tizanidina"])).toEqual([]);
  expect(evaluate(["ciprofloxacino otológico"], ["tizanidina"])).toEqual([]);
});
