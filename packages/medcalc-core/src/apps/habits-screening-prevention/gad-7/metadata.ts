import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "gad-7",
  name: "GAD-7",
  category: "habits-screening-prevention",
  description: "Rastreio de sintomas de ansiedade em sete itens para adultos.",
  version: "1.0.0",
  references: [
    "Spitzer RL et al. Arch Intern Med. 2006;166(10):1092–1097.",
    "Moreno AL et al. Temas Psicol. 2016;24(1):367–376.",
  ],
  tags: ["GAD7", "ansiedade", "ansiedade generalizada", "TAG", "saúde mental", "atenção primária"],
};
