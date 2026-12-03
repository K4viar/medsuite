import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2",
  name: "SpO2/FiO2 e equivalência com PaO2/FiO2",
  category: "renal-electrolytes-acid-base",
  description: "Relação S/F, faixas da Definição Global e estimativa de P/F no domínio de Rice",
  version: "2.1.0",
  references: [
    "Rice TW, Wheeler AP, Bernard GR, et al. Comparison of the SpO2/FiO2 ratio and the PaO2/FiO2 ratio in patients with acute lung injury or ARDS. Chest. 2007;132(2):410-417. doi:10.1378/chest.07-0617.",
    "Matthay MA, Arabi Y, Arroliga AC, et al. A New Global Definition of Acute Respiratory Distress Syndrome. Am J Respir Crit Care Med. 2024;209(1):37-47. doi:10.1164/rccm.202303-0558WS.",
    "Ferreira JC, et al. Orientações Práticas em Ventilação Mecânica. AMIB/SBPT. 2024. Temas 8 e 14. https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/12100249/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-11-1.pdf",
  ],
  tags: ["spo2/fio2", "s/f", "pao2/fio2", "p/f", "rice", "sara", "ards", "oximetria", "whitebook"],
};
