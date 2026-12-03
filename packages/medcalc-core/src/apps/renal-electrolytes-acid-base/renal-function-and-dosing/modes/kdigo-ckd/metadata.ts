import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "kdigo-ckd",
  name: "KDIGO 2024 · DRC",
  category: "renal-electrolytes-acid-base",
  description: "Classificação CGA e risco prognóstico pela TFGe e albuminúria.",
  version: "1.2.0",
  references: [
    "KDIGO 2024 Clinical Practice Guideline for the Evaluation and Management of CKD. Kidney Int. 2024;105(Suppl 4S):S117–S314.",
    "Ministério da Saúde. PCDT de Estratégias para Atenuar a Progressão da Doença Renal Crônica. Portaria Conjunta SAES/SECTICS nº 11/2024.",
  ],
  tags: [
    "KDIGO DRC",
    "doença renal crônica",
    "CKD",
    "CGA",
    "albuminúria",
    "mapa prognóstico renal",
  ],
};
