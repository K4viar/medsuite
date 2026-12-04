import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "parkland-queimadura",
  name: "Reposição Volêmica em Queimaduras (MS/Parkland e ABA)",
  category: "emergency-trauma",
  description:
    "Compara fluxos iniciais de 4 mL/kg/%SCQ do MS/Parkland e 2 mL/kg/%SCQ da ABA 2024 em adultos",
  version: "1.2.1",
  references: [
    "Baxter CR. Clin Plast Surg. 1974;1(4):693-703.",
    "Merck Manual Professional. Burns. Intravenous fluids section.",
    "WHO. Standards and recommendations for burns care in mass casualty incidents. Annex 3.",
    "American Burn Association. Advanced Burn Life Support Provider Manual.",
    "Cartotto R, et al. American Burn Association Clinical Practice Guidelines on Burn Shock Resuscitation. J Burn Care Res. 2024;45(3):565-589. DOI: 10.1093/jbcr/irad125.",
    "Brasil. Ministério da Saúde. Cartilha para tratamento de emergência das queimaduras. 2012.",
  ],
  tags: [
    "parkland",
    "queimadura",
    "scq",
    "tbsa",
    "ressuscitação volêmica",
    "ringer lactato",
    "whitebook",
  ],
};
