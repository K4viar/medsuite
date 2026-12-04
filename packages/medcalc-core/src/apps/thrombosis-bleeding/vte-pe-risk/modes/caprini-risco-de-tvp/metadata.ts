import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "caprini-risco-de-tvp",
  name: "Escore de Caprini",
  category: "thrombosis-bleeding",
  description: "Risco de tromboembolismo venoso em adultos cirúrgicos pelo Caprini RAM 2013",
  version: "3.0.0",
  references: [
    "Cronin M, et al. Clin Appl Thromb Hemost. 2019;25:1076029619838052. DOI: 10.1177/1076029619838052",
    "Gould MK, et al. CHEST 2012. Recomendações 3.6.1–3.6.7. DOI: 10.1378/chest.11-2297",
    "EBSERH HC-UFMG. Protocolo 304: profilaxia de TEV em pacientes clínicos, cirúrgicos e UTI. 2022.",
  ],
  tags: [
    "caprini",
    "risco de tvp",
    "risco de tev",
    "vte",
    "profilaxia",
    "trombose venosa profunda",
    "whitebook",
  ],
};
