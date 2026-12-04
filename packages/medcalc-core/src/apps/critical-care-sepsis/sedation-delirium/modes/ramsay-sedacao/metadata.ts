import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "ramsay-sedacao",
  name: "Escala de Ramsay",
  category: "critical-care-sepsis",
  description: "Classificação observacional de sedação de Ramsay, de 1 a 6",
  version: "1.1.1",
  references: [
    "Ramsay MAE, Savege TM, Simpson BRJ, Goodwin R. Controlled sedation with alphaxalone-alphadolone. BMJ. 1974;2(5920):656-659. doi:10.1136/bmj.2.5920.656.",
    "MSD Manual Professional Edition. The Ramsay Sedation Scale. https://www.msdmanuals.com/professional/multimedia/table/the-ramsay-sedation-scale",
    "Brasil. Ministério da Saúde, Conitec. Diretrizes Brasileiras para Tratamento Hospitalar do Paciente com COVID-19. Capítulo 3, Controle da Dor, Sedação e Delirium em Pacientes sob Ventilação Mecânica Invasiva. Relatório de Recomendação nº 672, outubro de 2021. https://www.gov.br/conitec/pt-br/midias/relatorios/2022/relatorio_diretrizesbrasileiras_tratamentohopitalar_pacientecovid_capitulo3.pdf",
  ],
  tags: ["ramsay", "sedação", "uti", "critical care", "agitação", "whitebook"],
};
