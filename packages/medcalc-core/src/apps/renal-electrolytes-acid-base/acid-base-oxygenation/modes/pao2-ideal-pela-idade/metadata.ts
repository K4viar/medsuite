import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "pao2-ideal-pela-idade",
  name: "PaO2 ideal pela idade",
  category: "renal-electrolytes-acid-base",
  description: "Média histórica de PaO2 esperada pela idade em ar ambiente ao nível do mar",
  version: "1.1.1",
  references: [
    "Sorbini CA, Grassi V, Solinas E, Muiesan G. Arterial Oxygen Tension in Relation to Age in Healthy Subjects. Respiration. 1968;25(1):3-13. doi:10.1159/000192549.",
    "Clinical Methods, NCBI Bookshelf. Arterial Blood Gases. https://www.ncbi.nlm.nih.gov/books/NBK371/",
    "MIT HST.542J Problem Set 9 Solutions. https://ocw.mit.edu/courses/hst-542j-quantitative-physiology-organ-transport-systems-spring-2004/413a46842b7ff6b85a29d5f6ac06164a_ps9_solutions.pdf",
    "Crapo RO, Jensen RL, Hegewald M, Tashkin DP. Arterial blood gas reference values for sea level and an altitude of 1,400 meters. Am J Respir Crit Care Med. 1999;160(5 Pt 1):1525-1531. doi:10.1164/ajrccm.160.5.9806006.",
  ],
  tags: ["pao2 ideal", "pao2 pela idade", "gasometria", "oxigenação", "idade", "whitebook"],
};
