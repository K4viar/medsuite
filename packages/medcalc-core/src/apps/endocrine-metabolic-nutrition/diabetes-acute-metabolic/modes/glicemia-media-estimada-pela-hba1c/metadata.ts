import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "glicemia-media-estimada-pela-hba1c",
  name: "Glicemia média estimada pela HbA1c",
  category: "endocrine-metabolic-nutrition",
  description: "Equação ADAG para estimar glicemia média a partir da HbA1c",
  version: "1.3.0",
  references: [
    "Nathan DM, et al. Diabetes Care. 2008;31(8):1473-1478. DOI:10.2337/dc08-0545.",
    "American Diabetes Association. eAG/A1C Conversion Calculator. https://professional.diabetes.org/glucose_calc.",
  ],
  tags: ["hba1c", "hemoglobina glicada", "glicemia média estimada", "eag", "diabetes", "whitebook"],
};
