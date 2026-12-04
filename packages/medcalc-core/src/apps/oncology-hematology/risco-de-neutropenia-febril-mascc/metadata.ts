import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "risco-de-neutropenia-febril-mascc",
  name: "Risco de Neutropenia Febril (MASCC)",
  category: "oncology-hematology",
  description: "Calcula o MASCC adulto para estratificação de complicações na neutropenia febril",
  version: "1.2.0",
  references: [
    "Klastersky J, et al. J Clin Oncol. 2000;18(16):3038-3051. DOI: 10.1200/JCO.2000.18.16.3038",
    "Klastersky J, Paesmans M. Support Care Cancer. 2013;21(5):1487-1495. DOI: 10.1007/s00520-013-1758-y",
    "Taplitz RA, et al. ASCO/IDSA. J Clin Oncol. 2018;36(14):1443-1453. DOI: 10.1200/JCO.2017.77.6211",
    "Freifeld AG, et al. IDSA. Clin Infect Dis. 2011;52:e56-e93. DOI: 10.1093/cid/cir073",
    "Klastersky J, et al. ESMO. Ann Oncol. 2016;27(suppl 5):v111-v118. DOI: 10.1093/annonc/mdw325",
    "HUAC-UFCG/EBSERH. Protocolo PRT.UHHO.008: Neutropenia Febril. 2024. https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-nordeste/huac-ufcg/acesso-a-informacao/gestao-documental/protocolos-clinicos/gerencia-de-atencao-a-saude-gas/divisao-medica/setor-de-cuidados-especializados/unidade-hematologia-hemoterapia-e-oncologia-uhho/prt-uhho-008-neutropenia-febril.pdf",
    "McMaster Textbook of Internal Medicine. MASCC risk-index score table.",
  ],
  tags: ["mascc", "neutropenia febril", "febrile neutropenia", "oncologia", "whitebook"],
};
