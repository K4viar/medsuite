import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "prognostico-paliativo-pap",
  name: "Escore Prognóstico Paliativo (PaP)",
  category: "functional-palliative",
  description: "Calcula Palliative Prognostic Score para sobrevida em 30 dias em câncer avançado",
  version: "2.0.0",
  references: [
    "Pirovano M, et al. J Pain Symptom Manage. 1999;17(4):231-239. DOI: 10.1016/S0885-3924(98)00145-6. PMID: 10203875",
    "Maltoni M, et al. J Pain Symptom Manage. 1999;17(4):240-247. DOI: 10.1016/S0885-3924(98)00146-8. PMID: 10203876",
    "Naylor C, et al. J Pain Symptom Manage. 2010;39(1):69-75. DOI: 10.1016/j.jpainsymman.2009.05.020.",
    "Brasil. Ministério da Saúde/INCA. Série Cuidados Paliativos, volume 1, Quadro 4.",
    "Scarpi E, Nanni O, Maltoni M. Cancers. 2022;14:2510. Tabela 1. DOI: 10.3390/cancers14102510.",
  ],
  tags: [
    "pap",
    "palliative prognostic score",
    "prognóstico paliativo",
    "cuidados paliativos",
    "whitebook",
  ],
};
