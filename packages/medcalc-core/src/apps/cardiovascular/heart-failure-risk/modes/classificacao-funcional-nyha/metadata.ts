import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "classificacao-funcional-nyha",
  name: "Classificação funcional NYHA",
  category: "cardiovascular",
  description:
    "Classes funcionais I–IV da NYHA para o estado sintomático atual na insuficiência cardíaca",
  version: "1.2.0",
  references: [
    "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024, Quadro 4.",
    "American Heart Association. Classification of Functional Capacity and Objective Assessment. 1994. https://professional.heart.org/en/guidelines-and-statements/classification",
    "AHA/ACC/ESC/WHF. Second Universal Definition of Heart Failure. 2026.",
  ],
  tags: ["nyha", "classe funcional", "insuficiência cardíaca", "cardiologia", "whitebook"],
};
