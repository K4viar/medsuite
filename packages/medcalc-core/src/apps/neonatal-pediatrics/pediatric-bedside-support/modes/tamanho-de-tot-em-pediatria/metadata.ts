import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "tamanho-de-tot-em-pediatria",
  name: "Tamanho de TOT em pediatria",
  category: "neonatal-pediatrics",
  description:
    "Estimativa inicial por idade de TOT com/sem cuff e profundidade oral, de 2 a 12 anos",
  version: "1.1.1",
  references: [
    "Cole F. Pediatric Formulas for the Anesthesiologist. AMA Am J Dis Child. 1957;94(6):672-673. DOI: 10.1001/archpedi.1957.04030070084009",
    "Khine HH et al. Comparison of cuffed and uncuffed endotracheal tubes in children during general anesthesia. Anesthesiology. 1997;86(3):627-631.",
    "Duracher C et al. Paediatr Anaesth. 2008;18(2):113-118. DOI: 10.1111/j.1460-9592.2007.02382.x",
    "Sociedade Brasileira de Pediatria. Recomendações para os Serviços de Emergências Pediátricas. 2021.",
    "AHA/AAP Pediatric Advanced Life Support Guidelines. 2025; ANZCOR Guideline 12.2. 2026.",
  ],
  tags: [
    "tamanho de tot em pediatria",
    "tubo orotraqueal pediátrico",
    "ett size",
    "intubação pediátrica",
    "pals",
    "uso pediátrico",
    "whitebook",
  ],
};
