import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "phq-9",
  name: "PHQ-9",
  category: "habits-screening-prevention",
  description:
    "Rastreio de sintomas depressivos em nove itens para adultos, com alerta de segurança do item 9.",
  version: "1.0.0",
  references: [
    "Kroenke K et al. J Gen Intern Med. 2001;16(9):606–613.",
    "Santos IS et al. Cad Saúde Pública. 2013;29(8):1533–1543.",
    "Ministério da Saúde. Linha de Cuidado para Depressão no Adulto. Avaliação e conduta.",
    "Ministério da Saúde. Linha de Cuidado para Depressão no Adulto. Manejo inicial na APS.",
    "Defense Health Agency. DHA-AI 6025.04. Depression and Suicide Risk Screening in Primary Care.",
  ],
  tags: ["PHQ9", "depressão", "sintomas depressivos", "saúde mental", "atenção primária"],
};
