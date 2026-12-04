import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "deficit-de-ferro-corporal",
  name: "Déficit de ferro corporal",
  category: "endocrine-metabolic-nutrition",
  description:
    "Estimativa aritmética do déficit total de ferro pela fórmula de Ganzoni (não prescritiva)",
  version: "1.1.0",
  references: [
    "Ganzoni AM. Eisen-Dextran intravenös. Schweiz Med Wochenschr. 1970;100(7):301-303. PMID 5413918.",
    "Ministério da Saúde (Brasil). PCDT Anemia por deficiência de ferro (Portaria SAS/MS 1.247/2014; página atualizada em 20/01/2025).",
    "AEMPS/CIMA. Venofer 20 mg/mL ficha técnica, seção 4.2 (fórmula e limites do produto).",
    "CONITEC. Relatório 812/2023: carboximaltose férrica para anemia por deficiência de ferro.",
  ],
  tags: [
    "deficit de ferro",
    "ganzoni",
    "ferro intravenoso",
    "anemia ferropriva",
    "hemoglobina",
    "whitebook",
  ],
};
