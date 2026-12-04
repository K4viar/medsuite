import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "sas-agitacao-sedacao",
  name: "SAS",
  category: "critical-care-sepsis",
  description: "Sedation-Agitation Scale de Riker, de 1 a 7",
  version: "1.1.1",
  references: [
    "Riker RR, Picard JT, Fraser GL. Crit Care Med. 1999;27(7):1325-1329. DOI: 10.1097/00003246-199907000-00022",
    "Society of Critical Care Medicine. Riker Sedation-Agitation Scale assessment guide.",
    "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf",
  ],
  tags: ["sas", "sedation agitation scale", "sedação", "agitação", "uti", "whitebook"],
};
