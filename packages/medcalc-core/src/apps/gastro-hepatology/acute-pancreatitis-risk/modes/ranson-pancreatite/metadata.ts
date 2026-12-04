import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata = {
  id: "ranson-pancreatite",
  name: "Escore de Ranson (Pancreatite Aguda Não Relacionada a Cálculos Biliares)",
  category: "gastro-hepatology",
  description:
    "Estratifica prognóstico histórico em adultos pelos 11 critérios clássicos de admissão e 48 horas",
  version: "2.1.0",
  references: [
    "Ranson JH, et al. Surg Gynecol Obstet. 1974;139(1):69-81.",
    "Ranson JH. Am J Gastroenterol. 1982;77(9):633-638.",
    "de Campos T. Pancreatite aguda: consenso do XXXI Congresso Brasileiro de Cirurgiões. 2015.",
    "Cárdenas-Jaén K, et al. United European Gastroenterol J. 2026;14(5):e70190. DOI: 10.1002/ueg2.70190",
    "IAP/APA/EPC/IPC/JPS Working Group. Pancreatology. 2025;25(6):770-814. DOI: 10.1016/j.pan.2025.04.020",
    "Abu-El-Haija M, et al. NASPGHAN clinical report on pediatric acute pancreatitis. J Pediatr Gastroenterol Nutr. 2018;66(1):159-176.",
  ],
  tags: [
    "ranson",
    "pancreatite",
    "pancreatite aguda",
    "não biliar",
    "não relacionada a cálculos",
    "whitebook",
  ],
} satisfies CalculatorMetadata;
