import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "maggic-insuficiencia-cardiaca",
  name: "Escore MAGGIC (Insuficiência Cardíaca)",
  category: "cardiovascular",
  description:
    "Prognóstico de mortalidade em 1 e 3 anos na insuficiência cardíaca crônica pelo MAGGIC",
  version: "1.1.0",
  references: [
    "Pocock SJ, et al. Eur Heart J. 2013;34(19):1404-1413. doi:10.1093/eurheartj/ehs337.",
    "Paula GG, et al. Performance of the MAGGIC Score in Individuals with Heart Failure: Validation in a Brazilian Population. Arq Bras Cardiol. 2026;123(3):e20250614. doi:10.36660/abc.20250614.",
    "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024.",
    "AHA/ACC/HFSA Guideline for the Management of Heart Failure. 2022. doi:10.1161/CIR.0000000000001063.",
  ],
  tags: [
    "maggic",
    "insuficiência cardíaca",
    "heart failure",
    "prognóstico",
    "mortalidade",
    "whitebook",
  ],
};
