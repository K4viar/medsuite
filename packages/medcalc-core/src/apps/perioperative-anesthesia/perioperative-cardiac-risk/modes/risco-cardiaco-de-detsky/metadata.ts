import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "risco-cardiaco-de-detsky",
  name: "Índice de Risco Cardíaco de Detsky",
  category: "perioperative-anesthesia",
  description:
    "Índice histórico modificado de Detsky (1986) para eventos cardíacos perioperatórios em adultos submetidos a cirurgia não cardíaca; não é uma recomendação de conduta.",
  version: "1.1.0",
  references: [
    "Detsky AS, et al. Arch Intern Med. 1986;146(11):2131-2134. PMID: 3778043.",
    "Detsky AS, et al. J Gen Intern Med. 1986;1:211-219. doi:10.1007/BF02596184.",
    "Karnath BM. Preoperative Cardiac Risk Assessment. Am Fam Physician. 2002;66(10):1889-1896. https://www.aafp.org/pubs/afp/issues/2002/1115/p1889.html",
    "Gualandro DM, et al. Diretriz de Avaliação Cardiovascular Perioperatória da SBC 2024. Arq Bras Cardiol. 2024;121(9):e20240590. https://doi.org/10.36660/abc.20240590",
    "Thompson A, et al. 2024 AHA/ACC Multisociety Guideline for Perioperative Cardiovascular Management for Noncardiac Surgery. Circulation. https://doi.org/10.1161/CIR.0000000000001285",
    "Halvorsen S, et al. 2022 ESC Guidelines for non-cardiac surgery. Eur Heart J. 2022;43:3826-3924. https://doi.org/10.1093/eurheartj/ehac270",
  ],
  tags: [
    "detsky",
    "histórico",
    "risco cardíaco perioperatório",
    "preoperatório",
    "cirurgia não cardíaca",
    "whitebook",
  ],
};
