import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "bisap-mortalidade-de-pancreatite",
  name: "Escore BISAP",
  category: "gastro-hepatology",
  description:
    "Estratifica mortalidade hospitalar precoce em adultos nas primeiras 24 horas da pancreatite aguda",
  version: "2.0.0",
  references: [
    "Wu BU, et al. Gut. 2008;57(12):1698-1703. DOI: 10.1136/gut.2008.152702",
    "Gao W, Yang HX, Ma CE. PLoS One. 2015;10(6):e0130412. DOI: 10.1371/journal.pone.0130412",
    "de Campos T. Pancreatite aguda: consenso do XXXI Congresso Brasileiro de Cirurgiões. 2015.",
    "Cárdenas-Jaén K, et al. United European Gastroenterol J. 2026;14(5):e70190. DOI: 10.1002/ueg2.70190",
    "IAP/APA/EPC/IPC/JPS Working Group. Pancreatology. 2025;25(6):770-814. DOI: 10.1016/j.pan.2025.04.020",
    "Abu-El-Haija M, et al. NASPGHAN clinical report on pediatric acute pancreatitis. J Pediatr Gastroenterol Nutr. 2018;66(1):159-176.",
  ],
  tags: ["bisap", "pancreatite", "mortalidade de pancreatite", "pancreatite aguda", "whitebook"],
};
