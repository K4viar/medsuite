import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "curb-65",
  name: "CURB-65 / CRB-65",
  category: "respiratory-oxygenation",
  description: "Estratificação de gravidade da PAC pela versão Lim/NICE NG250",
  version: "1.2.0",
  references: [
    "Lim WS, et al. Thorax. 2003;58(5):377-382. DOI: 10.1136/thorax.58.5.377",
    "NICE. Pneumonia: diagnosis and management. NG250, 2025.",
    "Corrêa RA, et al. Recomendações para o manejo da pneumonia adquirida na comunidade 2018. J Bras Pneumol. 2018;44(5):405-423.",
  ],
  tools: [
    {
      id: "curb-65",
      name: "CURB-65",
      description:
        "Gravidade da pneumonia adquirida na comunidade com avaliação da ureia, conforme Lim/NICE NG250.",
      tags: ["CURB65", "CURB-65", "pneumonia"],
      selection: "curb-65",
    },
    {
      id: "crb-65",
      name: "CRB-65",
      description:
        "Gravidade da pneumonia adquirida na comunidade sem dosagem de ureia, conforme NICE NG250.",
      tags: ["CRB65", "CRB-65", "pneumonia"],
      selection: "crb-65",
    },
  ],
  tags: ["pneumonia", "curb-65", "crb-65", "escore curb-65", "clínica médica", "emergência"],
};
