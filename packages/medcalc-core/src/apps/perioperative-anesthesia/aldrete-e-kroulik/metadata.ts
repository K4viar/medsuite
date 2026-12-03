import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "aldrete-e-kroulik",
  name: "Aldrete-Kroulik",
  category: "perioperative-anesthesia",
  description:
    "Aldrete modificado adulto para recuperação fase I na SRPA; cinco domínios de 0 a 2 e limiar ≥9 sem alta isolada",
  version: "1.1.0",
  references: [
    "Aldrete JA, Kroulik D. A postanesthetic recovery score. Anesth Analg. 1970;49(6):924-934. PMID: 5534693. https://pubmed.ncbi.nlm.nih.gov/5534693/",
    "Aldrete JA. The post-anesthesia recovery score revisited. J Clin Anesth. 1995;7(1):89-91. DOI: 10.1016/0952-8180(94)00001-K. https://doi.org/10.1016/0952-8180(94)00001-K",
    "EBSERH/CH-UFC-MEAC. Alta da Sala de Recuperação Pós-Anestésica, PRO.UBCME-MEAC.003 V2 (emissão 19/11/2025; revisão 19/11/2027). https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-nordeste/ch-ufc/acesso-a-informacao/protocolos-e-pops/protocolos-meac/maternidade-escola-assis-chateaubriand/anestesiologia/pro-med-anest-meac-013-v1-alta-da-sala-de-recuperacao-pos-anestesica.pdf/%40%40download/file",
    "OpenAnesthesia. PACU Discharge Criteria. Atualizado em 20/08/2025. https://www.openanesthesia.org/keywords/pacu-discharge-criteria/",
    "ASA Task Force. Practice Guidelines for Postanesthetic Care. Anesthesiology. 2013;118:291-307. DOI: 10.1097/ALN.0b013e31827773e9. https://www.asahq.org/~/media/sites/asahq/files/public/resources/standards-guidelines/practice-guidelines-for-postanesthetic-care.pdf",
    "SBA/WFSA. ATOTW 539 (14/01/2025): critérios de alta pós-anestésica pediátrica; níveis de SpO₂ da tabela são adultos. https://www.sbahq.org/wp-content/uploads/2025/06/ATOTW-539-pt-Criterios-de-alta-da-unidade-de-tratamento-pos-anestesico-e-consideracoes-sobre-paciente-rev.pdf",
  ],
  tags: [
    "aldrete",
    "kroulik",
    "recuperação fase I",
    "pós-anestésico",
    "sala de recuperação",
    "anestesia",
    "whitebook",
  ],
};
