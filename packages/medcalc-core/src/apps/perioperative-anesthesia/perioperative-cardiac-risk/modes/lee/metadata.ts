import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "lee",
  name: "Escore de Lee (RCRI original)",
  category: "perioperative-anesthesia",
  description:
    "Estima complicações cardíacas maiores na cirurgia não cardíaca maior pelo RCRI de Lee original",
  version: "1.1.1",
  references: [
    "Lee TH, et al. Circulation. 1999;100(10):1043-1049. DOI: 10.1161/01.CIR.100.10.1043. https://pubmed.ncbi.nlm.nih.gov/10477528/",
    "Gualandro DM, et al. Diretriz SBC de Avaliação Cardiovascular Perioperatória 2024. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590. https://doi.org/10.36660/abc.20240590",
    "Thompson A, et al. 2024 AHA/ACC multisociety guideline for perioperative cardiovascular management in noncardiac surgery. DOI: 10.1161/CIR.0000000000001285. https://doi.org/10.1161/CIR.0000000000001285",
    "Halvorsen S, et al. 2022 ESC Guidelines for non-cardiac surgery. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270. https://doi.org/10.1093/eurheartj/ehac270",
  ],
  tags: ["lee", "rcri", "risco cardíaco perioperatório", "cirurgia não cardíaca", "whitebook"],
};
