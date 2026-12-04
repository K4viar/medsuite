import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "ciwa-ar",
  name: "CIWA-Ar",
  category: "critical-care-sepsis",
  description: "Gravidade dos sintomas de abstinência alcoólica pela CIWA-Ar com faixas ASAM 2020.",
  version: "1.0.0",
  references: [
    "Sullivan JT et al. Br J Addict. 1989;84:1353–1357.",
    "Clinical Institute Withdrawal Assessment of Alcohol Scale, Revised (CIWA-Ar). Formulário reproduzido no SAMHSA TIP 42.",
    "ASAM Clinical Practice Guideline on Alcohol Withdrawal Management. 2020.",
    "Ministério da Saúde. Linha de Cuidado para Transtornos por Uso de Álcool no Adulto.",
  ],
  tags: [
    "CIWA",
    "abstinência alcoólica",
    "abstinencia alcoolica",
    "síndrome de abstinência",
    "delirium tremens",
    "ASAM",
  ],
};
