import type { CalculatorMetadata } from "../../../../../registry/contracts";

import { ACID_BASE_INSTRUMENTS } from "./instruments";

export const metadata: CalculatorMetadata = {
  id: "acid-base-electrolytes",
  name: "Ácido-base e eletrólitos",
  category: "renal-electrolytes-acid-base",
  description:
    "Cálculos de suporte para sódio, osmolalidade, ânion gap, cálcio, déficit hídrico, frações excretadas e crises hiperglicêmicas em adultos",
  version: "2.2.0",
  references: [
    "Sociedade Brasileira de Diabetes. Diagnóstico e tratamento da cetoacidose diabética. Diretriz SBD 2025; conteúdo revisto em 2023. DOI: 10.29327/5238993.2023-6",
    "Sociedade Brasileira de Diabetes. Manejo da síndrome hiperglicêmica hiperosmolar não cetótica. Diretriz SBD 2025. DOI: 10.29327/5660187.2025-5",
    "Umpierrez GE, et al. Hyperglycemic crises in adults with diabetes: a consensus report. Diabetes Care. 2024;47(8):1257-1275. DOI: 10.2337/dci24-0032",
    "Katz MA. N Engl J Med. 1973;289:843-844. DOI: 10.1056/NEJM197310182891607",
    "Hillier TA, et al. Am J Med. 1999;106(4):399-403. DOI: 10.1016/S0002-9343(99)00055-8",
    "Figge J, et al. Crit Care Med. 1998;26(11):1807-1810. DOI: 10.1097/00003246-199811000-00019",
    "Adrogué HJ, Madias NE. N Engl J Med. 2000;342:1493-1499. DOI: 10.1056/NEJM200005183422006",
    "Carvounis CP, et al. Kidney Int. 2002;62:2223-2229. DOI: 10.1046/j.1523-1755.2002.00683.x",
    "Abdelhafez MO, et al. Am J Med Sci. 2024;368(3):224-234. DOI: 10.1016/j.amjms.2024.04.021",
  ],
  tools: ACID_BASE_INSTRUMENTS.map(({ id, name, description, tags, selection }) => ({
    id,
    name,
    description,
    tags: [...tags],
    selection,
  })),
  tags: [
    "eletrólitos",
    "ácido-base",
    "anion gap",
    "osmolaridade",
    "cálculo da osmolaridade",
    "correção do cálcio pela albumina",
    "correção do sódio pela glicemia",
    "fração de excreção de sódio",
    "fena",
    "fração de excreção de ureia",
    "feurea",
    "dka",
    "hhs",
    "nefrologia",
  ],
};
