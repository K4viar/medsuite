import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "prognostico-paliativo-ppi",
  name: "Índice de Prognóstico Paliativo (PPI)",
  category: "functional-palliative",
  description: "Calcula Palliative Prognostic Index por PPS, ingesta oral e sintomas",
  version: "1.3.0",
  references: [
    "Morita T, et al. Support Care Cancer. 1999;7(3):128-133. DOI: 10.1007/s005200050242. PMID: 10335930",
    "Fernandes M, et al. ecancermedicalscience. 2021;15:1228. DOI: 10.3332/ecancer.2021.1228. PMID: 34158832",
    "Brasil. Ministério da Saúde/INCA. A avaliação do paciente em cuidados paliativos, v. 1, 2022, Quadro 11, p. 47.",
  ],
  tags: [
    "ppi",
    "palliative prognostic index",
    "prognóstico paliativo",
    "cuidados paliativos",
    "whitebook",
  ],
};
