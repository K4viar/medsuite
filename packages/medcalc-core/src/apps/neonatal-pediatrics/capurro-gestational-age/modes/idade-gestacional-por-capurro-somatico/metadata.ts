import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "idade-gestacional-por-capurro-somatico",
  name: "Idade gestacional por Capurro somático",
  category: "neonatal-pediatrics",
  description: "Estimativa neonatal de idade gestacional pelo método de Capurro somático",
  version: "1.2.0",
  references: [
    "Capurro H, et al. J Pediatr. 1978;93(1):120-122. DOI: 10.1016/S0022-3476(78)80621-0",
    "Ministério da Saúde. Atenção à saúde do recém-nascido: guia para os profissionais de saúde, Vol. I.",
  ],
  tags: [
    "idade gestacional por capurro somático",
    "capurro somático",
    "idade gestacional neonatal",
    "neonatologia",
    "obstetrícia",
    "whitebook",
  ],
};
