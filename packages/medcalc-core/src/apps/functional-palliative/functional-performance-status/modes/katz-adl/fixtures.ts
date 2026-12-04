import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { KatzAdlInput, katzAdlResultSchema } from "./schema";

type Expected = Pick<
  typeof katzAdlResultSchema.Type,
  "dependentCount" | "functionalBand" | "score"
>;

// Formulário HIGN, p. 2 e seção BEST TOOL. Contagens neutras em 3 e 5 conforme apresentação do MedCalc.
export const fixtures = [
  {
    id: "0 atividades independentes",
    label: "0 atividades independentes",
    input: { bathing: 0, dressing: 0, toileting: 0, transferring: 0, continence: 0, feeding: 0 },
    expected: { score: 0, dependentCount: 6, functionalBand: "severe" },
  },
  {
    id: "1 atividades independentes",
    label: "1 atividades independentes",
    input: { bathing: 0, dressing: 0, toileting: 0, transferring: 0, continence: 0, feeding: 1 },
    expected: { score: 1, dependentCount: 5, functionalBand: "severe" },
  },
  {
    id: "2 atividades independentes",
    label: "2 atividades independentes",
    input: { bathing: 0, dressing: 0, toileting: 0, transferring: 0, continence: 1, feeding: 1 },
    expected: { score: 2, dependentCount: 4, functionalBand: "severe" },
  },
  {
    id: "3 atividades independentes",
    label: "3 atividades independentes",
    input: { bathing: 0, dressing: 0, toileting: 0, transferring: 1, continence: 1, feeding: 1 },
    expected: { score: 3, dependentCount: 3, functionalBand: null },
  },
  {
    id: "4 atividades independentes",
    label: "4 atividades independentes",
    input: { bathing: 0, dressing: 0, toileting: 1, transferring: 1, continence: 1, feeding: 1 },
    expected: { score: 4, dependentCount: 2, functionalBand: "moderate" },
  },
  {
    id: "5 atividades independentes",
    label: "5 atividades independentes",
    input: { bathing: 0, dressing: 1, toileting: 1, transferring: 1, continence: 1, feeding: 1 },
    expected: { score: 5, dependentCount: 1, functionalBand: null },
  },
  {
    id: "6 atividades independentes",
    label: "6 atividades independentes",
    input: { bathing: 1, dressing: 1, toileting: 1, transferring: 1, continence: 1, feeding: 1 },
    expected: { score: 6, dependentCount: 0, functionalBand: "full-function" },
  },
] satisfies ClinicalFixture<KatzAdlInput, Expected>[];
