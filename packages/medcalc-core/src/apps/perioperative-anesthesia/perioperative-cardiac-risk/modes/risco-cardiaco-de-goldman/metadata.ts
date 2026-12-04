import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "risco-cardiaco-de-goldman",
  name: "Índice de Risco Cardíaco de Goldman",
  category: "perioperative-anesthesia",
  description:
    "Índice multifatorial histórico de Goldman (1977) para complicações cardíacas graves ou morte em adultos submetidos a cirurgia não cardíaca; não é uma recomendação de conduta.",
  version: "1.1.0",
  references: [
    "Goldman L, et al. Multifactorial index of cardiac risk in noncardiac surgical procedures. N Engl J Med. 1977;297(16):845-850. https://doi.org/10.1056/NEJM197710202971601",
    "Gualandro DM, et al. Diretriz de Avaliação Cardiovascular Perioperatória da SBC 2024. Arq Bras Cardiol. 2024;121(9):e20240590. https://doi.org/10.36660/abc.20240590",
    "Thompson A, et al. 2024 AHA/ACC Multisociety Guideline for Perioperative Cardiovascular Management for Noncardiac Surgery. Circulation. https://doi.org/10.1161/CIR.0000000000001285",
    "Halvorsen S, et al. 2022 ESC Guidelines for non-cardiac surgery. Eur Heart J. 2022;43:3826-3924. https://doi.org/10.1093/eurheartj/ehac270",
  ],
  tags: [
    "goldman",
    "histórico",
    "risco cardíaco perioperatório",
    "preoperatório",
    "cirurgia não cardíaca",
    "whitebook",
  ],
};
