import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "lee-vasc",
  name: "Escore de Lee-Vasc (VSG-CRI)",
  category: "perioperative-anesthesia",
  description:
    "Estima eventos cardíacos adversos intra-hospitalares em cirurgia vascular arterial não emergencial pelo VSG-CRI",
  version: "2.0.0",
  references: [
    "Bertges DJ, et al. J Vasc Surg. 2010;52(3):674-683. DOI: 10.1016/j.jvs.2010.03.031. https://pubmed.ncbi.nlm.nih.gov/20570467/",
    "Gualandro DM, et al. Diretriz SBC de Avaliação Cardiovascular Perioperatória 2024. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590. https://doi.org/10.36660/abc.20240590",
    "Thompson A, et al. 2024 AHA/ACC multisociety guideline for perioperative cardiovascular management in noncardiac surgery. DOI: 10.1161/CIR.0000000000001285. https://doi.org/10.1161/CIR.0000000000001285",
    "Halvorsen S, et al. 2022 ESC Guidelines for non-cardiac surgery. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270. https://doi.org/10.1093/eurheartj/ehac270",
  ],
  tags: [
    "lee-vasc",
    "vsg-cri",
    "vascular surgery",
    "cirurgia vascular",
    "risco cardíaco",
    "whitebook",
  ],
};
