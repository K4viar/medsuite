import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "abcd2-ait",
  name: "Escore ABCD2 (AIT)",
  category: "neurology-stroke-coma",
  description: "Estratifica risco precoce de AVC após ataque isquêmico transitório",
  version: "1.0.2",
  references: [
    "Johnston SC, et al. Lancet. 2007;369(9558):283-292. DOI: 10.1016/S0140-6736(07)60150-0",
    "Ministério da Saúde. Linha de Cuidado do AVC no Adulto — Escore ABCD² para AIT",
    "NICE NG128. Stroke and transient ischaemic attack in over 16s (reviewed 2026)",
    "AHA Scientific Statement (2023). Diagnosis, Workup, Risk Reduction of TIA in the ED",
  ],
  tags: [
    "abcd2",
    "abcd²",
    "ait",
    "tia",
    "ataque isquêmico transitório",
    "risco de avc",
    "whitebook",
  ],
};
