import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "katz-adl",
  name: "Escala de Katz",
  category: "functional-palliative",
  description: "Avalia independência em seis atividades básicas pela versão numérica HIGN.",
  version: "1.0.0",
  references: [
    "Katz S et al. JAMA. 1963;185(12):914–919.",
    "Hartford Institute for Geriatric Nursing. Katz Index of Independence in Activities of Daily Living. Formulário.",
    "Hartford Institute for Geriatric Nursing. Katz Index of Independence in Activities of Daily Living. Interpretação.",
    "Ministério da Saúde. Linha de Cuidado de Demência. Diagnóstico precoce.",
  ],
  tags: ["Katz", "índice de Katz", "AVD", "atividades de vida diária", "geriatria", "demência"],
};
