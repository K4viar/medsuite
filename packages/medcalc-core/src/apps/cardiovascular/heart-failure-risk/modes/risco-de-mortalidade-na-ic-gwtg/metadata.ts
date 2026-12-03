import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "risco-de-mortalidade-na-ic-gwtg",
  name: "Risco de Mortalidade na IC (GWTG)",
  category: "cardiovascular",
  description:
    "Faixa de mortalidade na admissão por insuficiência cardíaca pelo GWTG-HF com pontuação de idade do pôster AHA de 2006",
  version: "1.2.0",
  references: [
    "Peterson PN, et al. Circ Cardiovasc Qual Outcomes. 2010;3(1):25-32. DOI: 10.1161/CIRCOUTCOMES.109.854877",
    "AHA. GWTG-HF Risk Score for In-Hospital Mortality, pôster de 2006.",
    "Nagai T, et al. Eur J Heart Fail. 2018;20(8):1179-1190. DOI: 10.1002/ejhf.1210",
    "Ferreira MBD, et al. A New Risk Score Based on Machine Learning in Patients with Acute Heart Failure: The ML-HF Score. Arq Bras Cardiol. 2025;122(11):e20250136. doi:10.36660/abc.20250136.",
    "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024.",
  ],
  tags: [
    "gwtg",
    "gwtg-hf",
    "get with the guidelines",
    "insuficiência cardíaca",
    "mortalidade na ic",
    "heart failure",
    "whitebook",
  ],
};
