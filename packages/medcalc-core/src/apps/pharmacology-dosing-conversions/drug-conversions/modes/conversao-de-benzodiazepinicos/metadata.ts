import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "conversao-de-benzodiazepinicos",
  name: "Conversão de benzodiazepínicos",
  category: "pharmacology-dosing-conversions",
  description:
    "Estimativa de dose equivalente entre benzodiazepínicos usando diazepam como referência",
  version: "1.1.1",
  references: [
    "Scottish Government Effective Prescribing & Therapeutics Division. Benzodiazepines and z-drugs: switching to diazepam. 2024.",
    "ASAM Joint Clinical Practice Guideline on Benzodiazepine Tapering. Dose equivalents appendix. 2025.",
  ],
  tags: [
    "benzodiazepinicos",
    "diazepam",
    "lorazepam",
    "alprazolam",
    "clonazepam",
    "equivalência",
    "whitebook",
  ],
};
