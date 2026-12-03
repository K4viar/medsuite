import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "imc-e-superficie-corporal",
  name: "IMC e Superfície Corporal",
  category: "endocrine-metabolic-nutrition",
  description: "IMC por faixa etária adulta e superfície corporal por Mosteller e Du Bois",
  version: "1.3.0",
  references: [
    "Quetelet A. Recherches sur le poids de l’homme aux différens âges. Mémoires de l’Académie royale des sciences et belles-lettres de Bruxelles. 1832;7:1-43. DOI: 10.3406/marb.1832.2745. https://doi.org/10.3406/marb.1832.2745",
    "Keys A, et al. Indices of relative weight and obesity. J Chronic Dis. 1972;25:329-343. DOI: 10.1016/0021-9681(72)90027-6. https://pubmed.ncbi.nlm.nih.gov/4650929/",
    "WHO. Obesity: preventing and managing the global epidemic. Technical Report Series 894; 2000. https://iris.who.int/bitstream/handle/10665/42330/WHO_TRS_894.pdf",
    "CDC. Adult BMI Categories (página oficial). https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html",
    "Brasil. Ministério da Saúde. Orientações para coleta e análise de dados antropométricos (SISVAN); 2011, página atualizada 2023. https://www.gov.br/saude/pt-br/composicao/saps/vigilancia-alimentar-e-nutricional/arquivos/orientacoes-para-a-coleta-e-analise-de-dados-antropometricos-em-servicos-de-saude/view",
    "SISVAN/DATASUS. Indicadores de saúde: adultos e idosos. https://tabnet.datasus.gov.br/cgi/SISVAN/CNV/notas_sisvan.html",
    "Lipschitz DA. Screening for nutritional status in the elderly. Prim Care. 1994;21(1):55-67. PMID: 8197257. https://pubmed.ncbi.nlm.nih.gov/8197257/",
    "Mosteller RD. Simplified calculation of body-surface area. N Engl J Med. 1987;317:1098. DOI: 10.1056/NEJM198710223171717. https://ptacts.uspto.gov/ptacts/public-informations/petitions/1549469/download-documents?artifactId=oBR3onjyLk34xOE6wzcf0cvQ9Rl6jCx8aiWdUx2asiIKshSr6nURZbY",
    "Du Bois D, Du Bois EF. A formula to estimate approximate surface area if height and weight be known. Arch Intern Med. 1916;17:863-871. DOI: 10.1001/archinte.1916.00080130010002. https://zenodo.org/records/1423319/files/article.pdf?download=1",
    "NCBI Bookshelf. Body Surface Area (formula variability and dosing limitations). https://www.ncbi.nlm.nih.gov/books/NBK559005/",
  ],
  tags: [
    "imc",
    "índice de massa corporal",
    "superfície corporal",
    "bsa",
    "mosteller",
    "du bois",
    "adulto",
  ],
};
