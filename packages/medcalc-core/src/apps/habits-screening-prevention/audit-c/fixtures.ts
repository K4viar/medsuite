import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { AuditCInput, auditCResultSchema } from "./schema";

type Expected = Pick<
  typeof auditCResultSchema.Type,
  "score" | "screenPositive" | "screeningCutoff"
>;

// Bradley 2007, Resultados. OMS 2001, Box 4 e Skip-outs.
export const fixtures = [
  {
    id: "Nunca, salto da OMS",
    label: "Nunca, salto da OMS",
    input: { frequency: 0 },
    expected: { score: 0, screeningCutoff: null, screenPositive: null },
  },
  {
    id: "Mulher, 2 pontos",
    label: "Mulher, 2 pontos",
    input: { frequency: 2, quantity: 0, heavyDrinking: 0, sex: "female" },
    expected: { score: 2, screeningCutoff: 3, screenPositive: false },
  },
  {
    id: "Mulher, 3 pontos",
    label: "Mulher, 3 pontos",
    input: { frequency: 3, quantity: 0, heavyDrinking: 0, sex: "female" },
    expected: { score: 3, screeningCutoff: 3, screenPositive: true },
  },
  {
    id: "Mulher, 4 pontos",
    label: "Mulher, 4 pontos",
    input: { frequency: 4, quantity: 0, heavyDrinking: 0, sex: "female" },
    expected: { score: 4, screeningCutoff: 3, screenPositive: true },
  },
  {
    id: "Homem, 3 pontos",
    label: "Homem, 3 pontos",
    input: { frequency: 3, quantity: 0, heavyDrinking: 0, sex: "male" },
    expected: { score: 3, screeningCutoff: 4, screenPositive: false },
  },
  {
    id: "Homem, 4 pontos",
    label: "Homem, 4 pontos",
    input: { frequency: 4, quantity: 0, heavyDrinking: 0, sex: "male" },
    expected: { score: 4, screeningCutoff: 4, screenPositive: true },
  },
  {
    id: "Homem, 5 pontos",
    label: "Homem, 5 pontos",
    input: { frequency: 4, quantity: 1, heavyDrinking: 0, sex: "male" },
    expected: { score: 5, screeningCutoff: 4, screenPositive: true },
  },
  {
    id: "Sem sexo de referência",
    label: "Sem sexo de referência",
    input: { frequency: 4, quantity: 4, heavyDrinking: 4 },
    expected: { score: 12, screeningCutoff: null, screenPositive: null },
  },
] satisfies ClinicalFixture<AuditCInput, Expected>[];
