import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "crusade-sangramento-pos-iam",
  name: "Escore CRUSADE",
  category: "cardiovascular",
  description: "Estratifica risco basal de sangramento maior intra-hospitalar no IAM sem supra",
  version: "1.1.0",
  references: [
    "Subherwal S, et al. Circulation. 2009;119(14):1873-1882. DOI: 10.1161/CIRCULATIONAHA.108.828541.",
    "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180",
    "ESC Guidelines for the management of acute coronary syndromes. Eur Heart J. 2023;44:3720-3826.",
  ],
  tags: [
    "crusade",
    "sangramento pós-iam",
    "sangramento pos iam",
    "nstemi",
    "iam sem supra",
    "whitebook",
  ],
};
