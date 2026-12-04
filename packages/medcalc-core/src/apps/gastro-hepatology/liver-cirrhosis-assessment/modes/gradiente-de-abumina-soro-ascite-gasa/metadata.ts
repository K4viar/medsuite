import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "gradiente-de-abumina-soro-ascite-gasa",
  name: "GASA",
  category: "gastro-hepatology",
  description:
    "Calcula o gradiente de albumina soro-ascite e classifica o padrão de hipertensão portal em 1,1 g/dL",
  version: "1.2.0",
  references: [
    "Runyon BA, et al. Ann Intern Med. 1992;117(3):215-220. DOI:10.7326/0003-4819-117-3-215.",
    "Hoefs JC. J Lab Clin Med. 1983;102(2):260-273. PMID:6864073.",
    "AASLD Liver Fellow Network. Why Timing Matters: Paracentesis on Admission for Cirrhosis with Ascites. 2025.",
    "EBSERH/HC-UFTM. Protocolo: Manejo de ascite e suas complicações. Versão 2, 2023.",
  ],
  tags: [
    "gasa",
    "saag",
    "gradiente albumina soro ascite",
    "ascite",
    "hipertensão portal",
    "whitebook",
  ],
};
