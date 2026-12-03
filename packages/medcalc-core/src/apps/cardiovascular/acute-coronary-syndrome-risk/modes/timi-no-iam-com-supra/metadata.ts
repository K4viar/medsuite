import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "timi-no-iam-com-supra",
  name: "Escore TIMI no IAM Com Supra",
  category: "cardiovascular",
  description: "Calcula TIMI risk score para IAM com supra de ST",
  version: "1.1.0",
  references: [
    "Morrow DA, et al. Circulation. 2000;102(17):2031-2037. DOI: 10.1161/01.CIR.102.17.2031.",
    "Ministério da Saúde. Protocolo Clínico de Síndromes Coronarianas Agudas, Anexo 2.",
    "2025 ACC/AHA/ACEP/NAEMSP/SCAI Guideline for the Management of Patients With Acute Coronary Syndromes.",
  ],
  tags: ["timi", "iam com supra", "stemi", "supra de st", "acs", "whitebook"],
};
