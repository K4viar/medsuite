import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "carga-tabagica",
  name: "Cálculo da Carga Tabágica",
  category: "habits-screening-prevention",
  description: "Calcula exposição cumulativa de cigarros em maços-ano (cigarros/dia × anos ÷ 20)",
  version: "1.2.0",
  references: [
    "NCI/NLM Common Data Elements. Person Cigarette Smoking History Pack Year Value. https://cde.nlm.nih.gov/deView?tinyId=Q1fNmemkyg",
    "NCI Dictionary of Cancer Terms. Pack year. https://www.cancer.gov/publications/dictionaries/cancer-terms/def/pack-year",
    "INCA. Câncer de pulmão: versão para população (atualizada em 13/07/2023). https://www.gov.br/inca/pt-br/assuntos/cancer/tipos/pulmao/versao-para-populacao/",
    "Agência Nacional de Saúde Suplementar. RN 644/2025, Anexo IV. https://bvsms.saude.gov.br/bvs/saudelegis/ans/2025/res_0644_30_09_2025.html",
    "US Preventive Services Task Force. Lung Cancer: Screening (2021). https://www.uspreventiveservicestaskforce.org/uspstf/recommendation/lung-cancer-screening",
  ],
  tags: ["carga tabágica", "maços-ano", "pack years", "tabagismo", "cigarros", "whitebook"],
};
