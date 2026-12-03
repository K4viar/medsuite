import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "braden-scale",
  name: "Escala de Braden",
  category: "functional-palliative",
  description:
    "Estratifica o risco de lesão por pressão em adultos pelas seis subescalas de Braden.",
  version: "1.0.0",
  references: [
    "Bergstrom N et al. Nurs Res. 1987;36(4):205–210.",
    "Bergstrom N, Demuth PJ, Braden BJ. Nurs Clin North Am. 1987;22(2):417–428.",
    "HC-UFMG/Ebserh. PRT.DIVE.007. Prevenção de Lesões por Pressão.",
    "Anvisa. Nota Técnica GVIMS/GGTES nº 05/2023. Prevenção de Lesão por Pressão.",
  ],
  tags: [
    "Braden",
    "lesão por pressão",
    "LPP",
    "úlcera por pressão",
    "escaras",
    "integridade cutânea",
  ],
};
