import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "meld-meld-na-cirrose",
  name: "MELD 3.0 / MELD-Na (Cirrose)",
  category: "gastro-hepatology",
  description:
    "Calcula as equações adulta e adolescente do MELD 3.0 conforme a idade na inscrição e aplica o ajuste etário do SNT brasileiro",
  version: "2.1.0",
  references: [
    "Brasil. Portaria GM/MS nº 8.041, de 25 de setembro de 2025, republicada em 21 de janeiro de 2026.",
    "Kim WR, et al. Gastroenterology. 2021;161:1887-1895. doi:10.1053/j.gastro.2021.08.050.",
    "Kwong AJ, et al. Hepatology. 2023;78(2):540-546. doi:10.1097/HEP.0000000000000352.",
    "HRSA/OPTN Policies, Policy 9.1.D, effective December 10, 2025.",
    "OPTN policy notice: addition of serum sodium to MELD calculation, 2016.",
    "Kim WR, et al. N Engl J Med. 2008;359(10):1018-1026. doi:10.1056/NEJMoa0801209.",
  ],
  tags: [
    "meld",
    "meld 3.0",
    "meld-na",
    "meldna",
    "meld meld-na cirrose",
    "cirrose",
    "transplante hepático",
    "snt",
    "sódio",
    "albumina",
    "whitebook",
  ],
};
