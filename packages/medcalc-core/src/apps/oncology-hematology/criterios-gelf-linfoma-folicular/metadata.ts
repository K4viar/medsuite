import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "criterios-gelf-linfoma-folicular",
  name: "Critérios GELF (Linfoma Folicular)",
  category: "oncology-hematology",
  description: "Rastreia alta carga tumoral no linfoma folicular pelo GELF modificado",
  version: "1.1.0",
  references: [
    "Ministério da Saúde. DDT do Linfoma Folicular, Portaria SAS/MS nº 1.051/2014. https://www.gov.br/conitec/pt-br/midias/artigos_publicacoes/ddt_linfomafolicular_10102014.pdf",
    "Ministério da Saúde. PCDT do Linfoma Folicular, Portaria Conjunta SAES/SCTIE nº 99/2026, seção 7.3.2. https://www.gov.br/saude/pt-br/assuntos/pcdt/l/linfoma-folicular/@@download/file",
    "HC-UFMG/EBSERH. PRT.UHON.341 Diagnóstico e tratamento do linfoma folicular, versão 02 (04/02/2026). https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-sudeste/hc-ufmg/saude/protocolos-assistenciais-hc-ufmg-ebserh/PRT_UHON_341_Diagnostico_tratamento_linfoma_folicular_V02.pdf",
    "Dreyling M, et al. ESMO Clinical Practice Guidelines for follicular lymphoma. Ann Oncol. 2021;32(3):298-308. DOI: 10.1016/j.annonc.2020.11.008",
    "Brice P, et al. GELF low-tumor-burden randomized study. J Clin Oncol. 1997;15(3):1110-1117. DOI: 10.1200/JCO.1997.15.3.1110",
  ],
  tags: [
    "gelf",
    "linfoma folicular",
    "alta carga tumoral",
    "follicular lymphoma",
    "hematologia",
    "whitebook",
  ],
};
