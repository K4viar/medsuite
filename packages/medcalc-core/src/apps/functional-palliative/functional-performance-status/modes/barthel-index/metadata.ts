import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "barthel-index",
  name: "Índice de Barthel",
  category: "functional-palliative",
  description:
    "Avalia independência em dez atividades básicas pela versão original do Índice de Barthel.",
  version: "1.0.0",
  references: [
    "Mahoney FI, Barthel DW. Md State Med J. 1965;14:61–65.",
    "Shah S et al. J Clin Epidemiol. 1989;42(8):703–709.",
    "Minosso JSM et al. Acta Paul Enferm. 2010;23(2):218–223.",
  ],
  tags: [
    "Barthel",
    "índice de Barthel",
    "AVD",
    "atividades de vida diária",
    "geriatria",
    "reabilitação",
  ],
};
