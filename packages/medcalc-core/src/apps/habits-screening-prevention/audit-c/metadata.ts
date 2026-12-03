import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "audit-c",
  name: "AUDIT-C",
  category: "habits-screening-prevention",
  description: "Rastreio do padrão de consumo de álcool em três perguntas para adultos.",
  version: "1.0.0",
  references: [
    "Bush K et al. Arch Intern Med. 1998;158(16):1789–1795.",
    "Bradley KA et al. Alcohol Clin Exp Res. 2007;31(7):1208–1217.",
    "OMS. AUDIT: Guidelines for Use in Primary Care. 2ª ed. 2001.",
    "Ministério da Saúde. Transtornos por uso de álcool no adulto. Planejamento terapêutico na APS.",
  ],
  tags: ["AUDIT C", "AUDIT-3", "AUDIT3", "consumo de álcool", "uso de álcool", "atenção primária"],
};
