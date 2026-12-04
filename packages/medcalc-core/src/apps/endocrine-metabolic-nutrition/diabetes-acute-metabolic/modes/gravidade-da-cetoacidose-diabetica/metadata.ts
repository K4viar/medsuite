import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "gravidade-da-cetoacidose-diabetica",
  name: "Gravidade da Cetoacidose Diabética",
  category: "endocrine-metabolic-nutrition",
  description: "Confirma a tríade D/K/A e classifica a gravidade da DKA adulta",
  version: "1.3.1",
  references: [
    "Umpierrez GE, et al. Hyperglycemic Crises in Adults With Diabetes: A Consensus Report. Diabetes Care. 2024;47(8):1257-1275. DOI:10.2337/dci24-0032.",
    "Umpierrez GE, et al. Hyperglycemic Crises in Adults With Diabetes: A Consensus Report. Full text (PMC11272983). https://pmc.ncbi.nlm.nih.gov/articles/PMC11272983/",
    "American Diabetes Association Professional Practice Committee. Diabetes Care in the Hospital: Standards of Care in Diabetes—2026. Diabetes Care. 2026;49(Suppl 1):S339-S355. DOI:10.2337/dc26-S016. https://pmc.ncbi.nlm.nih.gov/articles/PMC12690180/",
    "Endotext. Diabetic Ketoacidosis. Table 2 severity classification. Updated 2026-01-31. https://www.ncbi.nlm.nih.gov/books/NBK620701/table/diab_keto.T.severity_of_diabetic_ketoaci/",
    "Sociedade Brasileira de Diabetes. Diagnóstico e tratamento da cetoacidose diabética. Diretriz SBD Ed. 2026 (capítulo com última revisão indicada em 27/03/2023). DOI:10.29327/5238993.2023-6. https://diretriz.diabetes.org.br/diagnostico-e-tratamento-da-cetoacidose-diabetica/",
  ],
  tags: ["cetoacidose diabética", "dka", "diabetic ketoacidosis", "gravidade dka", "whitebook"],
};
