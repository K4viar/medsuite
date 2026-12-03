import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "relacao-pao2-fio2-ards",
  name: "Relação PaO2/FiO2",
  category: "renal-electrolytes-acid-base",
  description: "Relação P/F com correção opcional de altitude e faixas da Definição Global de SARA",
  version: "2.1.0",
  references: [
    "ARDS Definition Task Force; Ranieri VM, Rubenfeld GD, Thompson BT, et al. Acute respiratory distress syndrome: the Berlin Definition. JAMA. 2012;307(23):2526-2533. doi:10.1001/jama.2012.5669.",
    "Matthay MA, Arabi Y, Arroliga AC, et al. A New Global Definition of Acute Respiratory Distress Syndrome. Am J Respir Crit Care Med. 2024;209(1):37-47. doi:10.1164/rccm.202303-0558WS.",
    "Ferreira JC, et al. Orientações Práticas em Ventilação Mecânica. AMIB/SBPT. 2024. Tema 14: diagnóstico e classificação atual da SARA. https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/12100249/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-11-1.pdf",
  ],
  tags: [
    "pao2/fio2",
    "p/f",
    "sara",
    "ards",
    "definição global",
    "hipoxemia",
    "oxigenação",
    "whitebook",
  ],
};
