import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "conversao-de-opioides",
  name: "Conversão de opioides",
  category: "pharmacology-dosing-conversions",
  description:
    "Estimativa de exposição em MME/dia para opioides comuns, sem conversão de dose para rotação",
  version: "1.2.0",
  references: [
    "CDC Clinical Practice Guideline for Prescribing Opioids for Pain — United States, 2022. MMWR 2022;71(3):1-95.",
  ],
  tags: [
    "opioides",
    "mme",
    "morfina equivalente",
    "oxicodona",
    "fentanil",
    "metadona",
    "analgesia",
    "whitebook",
  ],
};
