import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "performance-karnofsky-kps",
  name: "Karnofsky Performance Status",
  category: "functional-palliative",
  description:
    "KPS-BR de 100 a 0 em decrementos de 10 pontos para adultos em oncologia e cuidados paliativos",
  version: "1.1.0",
  references: [
    "Karnofsky DA, Burchenal JH. The clinical evaluation of chemotherapeutic agents in cancer. 1949. https://ecog-acrin.org/resources/ecog-performance-status/",
    "Instituto Nacional de Câncer (INCA). Série Cuidados Paliativos, volume 1, Quadro 2. https://www.inca.gov.br/sites/ufu.sti.inca.local/files/media/document/completo_serie_cuidados_paliativos_volume_1.pdf",
    "Instituto Nacional de Câncer (INCA). Série Cuidados Paliativos, volume 2. https://www.inca.gov.br/sites/ufu.sti.inca.local/files//media/document//serie_cuidados_paliativos_volume_2_completo.pdf",
    "Ferreira PCS, Moreira MN, Lourenço RA. Adaptação transcultural do instrumento Karnofsky Performance Status para o português do Brasil. Rev Col Bras Cir. 2024;51:e20243771. https://doi.org/10.1590/0100-6991e-20243771 (KPS-BR).",
    "Peus D, et al. BMC Med Inform Decis Mak. 2013;13:72. Table 1. DOI: 10.1186/1472-6947-13-72",
  ],
  tags: [
    "karnofsky",
    "kps",
    "kps-br",
    "performance status",
    "oncologia",
    "funcionalidade",
    "whitebook",
  ],
};
