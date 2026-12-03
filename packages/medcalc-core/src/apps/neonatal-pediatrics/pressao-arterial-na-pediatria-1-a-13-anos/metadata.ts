import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "pressao-arterial-na-pediatria-1-a-13-anos",
  name: "Classificação de PA pediátrica por limiares informados",
  category: "neonatal-pediatrics",
  description:
    "Classifica PA de 1–12 anos com P90/P95 específicos de idade, sexo e altura já consultados; aos 13 anos aplica limiares absolutos",
  version: "1.1.1",
  references: [
    "Brandão AA, et al. Diretriz Brasileira de Hipertensão Arterial – 2025. Arq Bras Cardiol. 2025;122(9):e20250624. DOI: 10.36660/abc.20250624",
    "Flynn JT, et al. Pediatrics. 2017;140(3):e20171904 (correção de cabeçalho 2018). DOI: 10.1542/peds.2017-1904",
  ],
  tags: [
    "classificação pressão arterial pediátrica",
    "pa pediátrica",
    "hipertensão pediátrica",
    "percentil pressão arterial",
    "aap 2017",
    "uso pediátrico",
    "whitebook",
  ],
};
