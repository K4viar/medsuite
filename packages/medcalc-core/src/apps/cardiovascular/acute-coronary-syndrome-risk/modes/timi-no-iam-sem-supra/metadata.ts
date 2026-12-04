import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "timi-no-iam-sem-supra",
  name: "Escore TIMI no IAM Sem Supra",
  category: "cardiovascular",
  description: "Calcula TIMI risk score para IAM sem supra/angina instável",
  version: "1.1.0",
  references: [
    "Antman EM, et al. JAMA. 2000;284(7):835-842. DOI: 10.1001/jama.284.7.835.",
    "Ministério da Saúde. Protocolo Clínico de Síndromes Coronarianas Agudas, Anexo 2.",
    "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180",
    "2025 ACC/AHA/ACEP/NAEMSP/SCAI Guideline for the Management of Patients With Acute Coronary Syndromes.",
  ],
  tags: ["timi", "iam sem supra", "nstemi", "angina instável", "acs", "whitebook"],
};
