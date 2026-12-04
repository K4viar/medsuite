import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "pneumonia-disposition",
  name: "PSI/PORT Pneumonia",
  category: "respiratory-oxygenation",
  description:
    "Pneumonia Severity Index para risco e disposição em pneumonia adquirida na comunidade",
  version: "1.1.0",
  references: [
    "Fine MJ, et al. N Engl J Med. 1997;336(4):243-250. DOI: 10.1056/NEJM199701233360402",
    "Corrêa RA, et al. J Bras Pneumol. 2018;44(5):405-423. DOI: 10.1590/S1806-37562018000000130",
    "Metlay JP, et al. Am J Respir Crit Care Med. 2019;200(7):e45-e67. DOI: 10.1164/rccm.201908-1581ST",
    "Jones BE, et al. Am J Respir Crit Care Med. 2026;212(1):24-44. DOI: 10.1164/rccm.202507-1692ST",
  ],
  tags: [
    "pneumonia",
    "psi",
    "port",
    "escore psi",
    "gravidade na pneumonia",
    "disposição",
    "clínica médica",
    "emergência",
  ],
};
