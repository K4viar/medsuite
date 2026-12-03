import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "rass-agitacao-sedacao",
  name: "RASS",
  category: "critical-care-sepsis",
  description: "Richmond Agitation-Sedation Scale de +4 a -5",
  version: "1.1.1",
  references: [
    "Sessler CN, Gosnell MS, Grap MJ, et al. The Richmond Agitation-Sedation Scale: Validity and reliability in adult intensive care unit patients. Am J Respir Crit Care Med. 2002;166(10):1338-1344. doi:10.1164/rccm.2107138.",
    "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf",
    "Lewis K, Balas MC, Stollings JL, et al. Focused update to SCCM PADIS guidelines. Crit Care Med. 2025;53(3):e711-e727.",
  ],
  tags: ["rass", "sedação", "agitação", "uti", "delirium", "whitebook"],
};
