import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "teste-de-fagerstrom",
  name: "Teste de Fagerström",
  category: "habits-screening-prevention",
  description:
    "Triagem de dependência à nicotina em fumantes adultos de cigarros (Fagerström, 0–10 pontos)",
  version: "1.2.0",
  references: [
    "Heatherton TF, et al. Br J Addict. 1991;86(9):1119-1127. DOI: 10.1111/j.1360-0443.1991.tb01879.x",
    "INCA. Teste de Fagerström (atualizado em 13/04/2026). https://www.gov.br/inca/pt-br/assuntos/gestor-e-profissional-de-saude/programa-nacional-de-controle-do-tabagismo/teste-de-fargestrom",
    "Ministério da Saúde. PCDT do Tabagismo (página atualizada em 21/01/2025). https://www.gov.br/saude/pt-br/assuntos/pcdt/t/tabagismo/view",
    "NIDA Data Share. Fagerstrom Test for Nicotine Dependence (FTND). https://datashare.nida.nih.gov/instrument/fagerstrom-test-for-nicotine-dependence",
    "Meneses-Gaya IC, et al. As propriedades psicométricas do Teste de Fagerström. J Bras Pneumol. 2009;35(1). DOI: 10.1590/S1806-37132009000100011",
  ],
  tags: [
    "fagerstrom",
    "tabagismo",
    "nicotina",
    "cessação tabagismo",
    "dependência nicotínica",
    "whitebook",
  ],
};
