import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "fibrose-da-doenca-hepatica-gordurosa-nao-alcoolica",
  name: "NAFLD Fibrosis Score (NFS) para MASLD/DHEM",
  category: "gastro-hepatology",
  description: "Instrumento histórico NFS para probabilidade de fibrose avançada em MASLD/DHEM",
  version: "2.1.0",
  references: [
    "Angulo P, et al. Hepatology. 2007;45(4):846-854. DOI:10.1002/hep.21496.",
    "Schmitz SMT, et al. BMC Gastroenterol. 2020;20:254. Formula summary for NFS equation and cutoffs.",
    "Rinella ME, et al. AASLD NAFLD Practice Guidance. Hepatology. 2023;77(5):1797-1835. DOI:10.1097/HEP.0000000000000323.",
    "EASL-EASD-EASO Clinical Practice Guidelines on MASLD. J Hepatol. 2024. DOI:10.1016/j.jhep.2024.04.031.",
    "Rinella ME, et al. Multisociety Delphi consensus on SLD nomenclature. J Hepatol. 2023. DOI:10.1016/j.jhep.2023.06.003.",
    "Sociedade Brasileira de Diabetes. Manejo da DHEM no diabetes tipo 2 e pré-diabetes. Diretriz 2025.",
  ],
  tags: [
    "nafld fibrosis score",
    "nfs",
    "masld",
    "mash",
    "dhem",
    "dhgna",
    "esteatose hepática",
    "fibrose",
    "nash",
    "whitebook",
  ],
};
