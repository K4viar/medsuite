import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "risco-de-arritmia-ventricular",
  name: "Tisdale — risco de prolongamento do QTc",
  category: "cardiovascular",
  description:
    "Estratifica prolongamento importante do QTc na população original de cuidados cardíacos",
  version: "1.1.0",
  references: [
    "Tisdale JE, et al. Circ Cardiovasc Qual Outcomes. 2013;6(4):479-487. doi:10.1161/CIRCOUTCOMES.113.000152.",
    "Tisdale JE, et al. Drug-Induced Arrhythmias: A Scientific Statement From the AHA. Circulation. 2020;142:e214-e233. doi:10.1161/CIR.0000000000000905.",
  ],
  tags: [
    "tisdale",
    "qtc",
    "torsades",
    "arritmia ventricular",
    "risco de arritmia ventricular",
    "whitebook",
  ],
};
