import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "iss-gravidade-no-trauma",
  name: "ISS (Gravidade no Trauma)",
  category: "emergency-trauma",
  description:
    "Calcula Injury Severity Score a partir das maiores severidades AIS por região corporal",
  version: "1.1.0",
  references: [
    "Baker SP, et al. J Trauma. 1974;14(3):187-196.",
    "BMC Med Res Methodol. 2022;22:90. Injury severity score operational definition.",
    "Peng J, et al. PLoS One. 2015;10(7):e0134821. DOI: 10.1371/journal.pone.0134821.",
    "Ministério da Saúde. Protocolos de suporte ao trauma, seção ISS (BVS/MS, p. 27).",
  ],
  tags: [
    "iss",
    "injury severity score",
    "iss gravidade no trauma",
    "trauma",
    "ais",
    "politrauma",
    "whitebook",
  ],
};
