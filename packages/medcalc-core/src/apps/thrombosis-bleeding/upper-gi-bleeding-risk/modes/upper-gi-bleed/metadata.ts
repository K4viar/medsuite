import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "upper-gi-bleed",
  name: "Glasgow-Blatchford (GBS)",
  category: "thrombosis-bleeding",
  description:
    "Glasgow-Blatchford Score pre-endoscópico para risco e disposição em sangramento digestivo alto",
  version: "1.1.1",
  references: [
    "Blatchford O, et al. Lancet. 2000;356(9238):1318-1321. DOI: 10.1016/S0140-6736(00)02816-6",
    "Stanley AJ, et al. BMJ. 2017;356:i6432. DOI: 10.1136/bmj.i6432",
    "Laine L, et al. Am J Gastroenterol. 2021;116(5):899-917. DOI: 10.14309/ajg.0000000000001245",
    "Gralnek IM, et al. Endoscopy. 2021;53(3):300-332. DOI: 10.1055/a-1369-5274",
    "NICE CG141. Acute upper gastrointestinal bleeding: full guideline, Table 9.",
  ],
  tags: [
    "sangramento digestivo",
    "glasgow-blatchford",
    "glasgow blatchford score",
    "gbs",
    "emergência",
    "gastroenterologia",
  ],
};
