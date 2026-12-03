import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "khorana-risco-de-tev",
  name: "Escore de Khorana (Risco de TEV)",
  category: "thrombosis-bleeding",
  description:
    "Estratifica risco de tromboembolismo venoso em câncer ambulatorial iniciando quimioterapia",
  version: "1.1.0",
  references: [
    "Khorana AA, et al. Blood. 2008;111(10):4902-4907, Table 3. DOI: 10.1182/blood-2007-10-116327",
    "Key NS, et al. J Clin Oncol. 2023;41(16):3063-3071, Recommendation 2.2. DOI: 10.1200/JCO.23.00294",
  ],
  tags: [
    "khorana",
    "risco de tev",
    "vte cancer",
    "tromboembolismo venoso",
    "câncer",
    "quimioterapia",
    "whitebook",
  ],
};
