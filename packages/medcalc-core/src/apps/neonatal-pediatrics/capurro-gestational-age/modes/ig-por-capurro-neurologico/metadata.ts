import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "ig-por-capurro-neurologico",
  name: "IG por Capurro neurológico",
  category: "neonatal-pediatrics",
  description: "Estimativa neonatal de idade gestacional pelo Capurro somatoneurológico",
  version: "1.2.0",
  references: [
    "Capurro H, et al. J Pediatr. 1978;93(1):120-122. DOI: 10.1016/S0022-3476(78)80621-0",
    "Ministério da Saúde. Manual de assistência ao recém-nascido (1994), quadro 1 e descrição dos achados, pp. 35–36.",
    "Ministério da Saúde. Atenção à saúde do recém-nascido: guia para os profissionais de saúde, Vol. I.",
  ],
  tags: [
    "ig por capurro neurológico",
    "capurro neurológico",
    "capurro somatoneurológico",
    "idade gestacional neonatal",
    "neonatologia",
    "obstetrícia",
    "whitebook",
  ],
};
