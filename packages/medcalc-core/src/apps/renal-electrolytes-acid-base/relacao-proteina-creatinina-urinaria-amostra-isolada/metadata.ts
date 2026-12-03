import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "relacao-proteina-creatinina-urinaria-amostra-isolada",
  name: "Relação proteína/creatinina urinária",
  category: "renal-electrolytes-acid-base",
  description:
    "Quantificação de proteína total por creatinina em amostra urinária isolada de adulto não gestante",
  version: "2.1.0",
  references: [
    "Ginsberg JM, Chang BS, Matarese RA, Garella S. Use of single voided urine samples to estimate quantitative proteinuria. N Engl J Med. 1983;309:1543-1546. doi:10.1056/NEJM198312223092503. https://pubmed.ncbi.nlm.nih.gov/6656849/",
    "Samaan F, et al. Recomendações da Sociedade Brasileira de Nefrologia para o manejo da doença renal crônica na atenção primária à saúde. Braz J Nephrol. 2026;48:e20260093. Tabela 3. https://www.scielo.br/j/jbn/a/WL7s6v8JmSF5FdPVtgqWbsh/?lang=pt",
    "KDIGO 2024 Clinical Practice Guideline for the Evaluation and Management of Chronic Kidney Disease. https://kdigo.org/guidelines/ckd-evaluation-and-management/",
    "FEBRASGO. Hipertensão arterial crônica e gravidez. Femina. 2025;53(2):117–123. Quadro 2, p. 119. https://www.febrasgo.org.br/media/k2/attachments/FeminaZn2ZdeZ2025.pdf",
  ],
  tags: [
    "proteinúria",
    "proteina creatinina urinaria",
    "pcr urinaria",
    "upcr",
    "doença renal crônica",
    "whitebook",
  ],
};
