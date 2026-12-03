import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "bishop-score",
  name: "Escore de Bishop",
  category: "obstetrics-fetal",
  description: "Avaliação cervical pré-indução do trabalho de parto",
  version: "1.2.0",
  references: [
    "Bishop EH. Pelvic scoring for elective induction. Obstet Gynecol. 1964;24:266-268.",
    "NICE NG207. Inducing labour, recomendações 1.3.7–1.3.9 (2021).",
    "ACOG Clinical Practice Guideline: Cervical Ripening in Pregnancy (2025).",
    "EBSERH/MEAC. Indução de trabalho de parto com feto vivo. PRO.UOBT-MEAC.032, V7, 17/12/2025.",
    "ANS. Parto Adequado: estratégias de qualificação da jornada da gestante (2023).",
  ],
  tags: [
    "obstetrícia",
    "indução do parto",
    "índice de bishop",
    "escore de bishop",
    "avaliação cervical",
  ],
};
