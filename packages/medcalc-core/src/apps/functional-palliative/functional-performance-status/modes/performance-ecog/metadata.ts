import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "performance-ecog",
  name: "Performance ECOG",
  category: "functional-palliative",
  description:
    "Performance status ECOG de 0 a 5 para adultos em oncologia, com descritores ECOG-ACRIN/INCA",
  version: "1.1.0",
  references: [
    "ECOG-ACRIN Cancer Research Group. ECOG Performance Status. https://ecog-acrin.org/resources/ecog-performance-status/",
    "Instituto Nacional de Câncer (INCA). Série Cuidados Paliativos, volume 1, Quadro 3. https://www.inca.gov.br/sites/ufu.sti.inca.local/files/media/document/completo_serie_cuidados_paliativos_volume_1.pdf",
    "Instituto Nacional de Câncer (INCA). Série Cuidados Paliativos, volume 2. https://www.inca.gov.br/sites/ufu.sti.inca.local/files//media/document//serie_cuidados_paliativos_volume_2_completo.pdf",
    "Oken MM, et al. Am J Clin Oncol. 1982;5(6):649-655. DOI: 10.1097/00000421-198212000-00014",
  ],
  tags: ["ecog", "performance status", "oncologia", "funcionalidade", "prognóstico", "whitebook"],
};
