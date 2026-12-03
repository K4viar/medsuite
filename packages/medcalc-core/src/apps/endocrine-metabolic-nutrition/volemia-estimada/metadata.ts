import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "volemia-estimada",
  name: "Volemia estimada",
  category: "endocrine-metabolic-nutrition",
  description:
    "Estimativa antropométrica adulta de volume sanguíneo pela equação de Nadler; não é medição direta",
  version: "1.3.0",
  references: [
    "Nadler SB, Hidalgo JU, Bloch T. Prediction of blood volume in normal human adults. Surgery. 1962;51(2):224-232. PMID: 21936146. https://ptacts.uspto.gov/ptacts/public-informations/petitions/1558360/download-documents?artifactId=MAPpQIVE54fmbtsyitT2SfoPYvhpU11Tg7I1TXHsEFy4UyANJVHqHzs",
    "Sharma R, Sharma S. Physiology, Blood Volume. StatPearls/NCBI Bookshelf (updated 2023). https://www.ncbi.nlm.nih.gov/books/NBK526077/",
    "Lemmens HJ, Bernstein DP, Brodsky JB. Estimating blood volume in obese and morbidly obese patients. Obes Surg. 2006;16(6):773-776. PMID: 16756741. https://pubmed.ncbi.nlm.nih.gov/16756741/",
    "Raymond C, et al. Performance of Total Blood Volume Algorithms in Obesity and Severe Obesity. J Clin Apher. 2025. https://doi.org/10.1002/jca.70038",
    "Brasil. Ministério da Saúde. Guia para o uso de hemocomponentes. 2ª ed., 1ª reimpressão, 2015 (regra simplificada de 70 mL/kg em usos específicos). https://bvsms.saude.gov.br/bvs/publicacoes/guia_uso_hemocomponentes_2ed.pdf",
    "Brasil. Ministério da Saúde. Gerenciamento de Sangue do Paciente (PBM), página oficial. https://www.gov.br/saude/pt-br/assuntos/saude-de-a-a-z/g/gerenciamento-de-sangue-do-paciente/gerenciamento-de-sangue-do-paciente/",
  ],
  tags: ["volemia", "volume sanguíneo", "nadler", "sangramento", "transfusão", "whitebook"],
};
