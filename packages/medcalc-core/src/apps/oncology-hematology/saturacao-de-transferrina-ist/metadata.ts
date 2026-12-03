import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "saturacao-de-transferrina-ist",
  name: "Saturação de transferrina",
  category: "oncology-hematology",
  description: "Cálculo contextual do IST a partir de ferro sérico e CTLF/TIBC; não diagnóstico",
  version: "1.3.0",
  references: [
    "Mayo Clinic Laboratories. Iron and Total Iron-Binding Capacity, Serum (SFEC). Calculation and interpretation.",
    "ARUP Laboratories Test Directory. Iron and Iron Binding Capacity (0020420). Reference interval.",
    "Ministério da Saúde. PCDT Anemia na Doença Renal Crônica (Portaria SAS/MS nº 365/2017; anexo alterado em 2018).",
    "KDIGO. 2026 Clinical Practice Guideline for the Management of Anemia in CKD.",
    "Bacon BR, et al. AASLD Practice Guideline. Hepatology. 2011;54(1):328-343. DOI: 10.1002/hep.24330.",
  ],
  tags: [
    "saturação de transferrina",
    "ist",
    "ferro sérico",
    "tibc",
    "ctlf",
    "ferritina",
    "whitebook",
  ],
};
