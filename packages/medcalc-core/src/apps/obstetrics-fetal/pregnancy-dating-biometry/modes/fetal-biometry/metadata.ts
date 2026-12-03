import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "fetal-biometry",
  name: "Biometria Fetal",
  category: "obstetrics-fetal",
  description:
    "Biometria fetal essencial nas curvas Hadlock: DBP, CC, CA, fêmur e comparação do PFE informado por idade gestacional.",
  version: "1.3.0",
  tags: [
    "obstetrícia",
    "biometria fetal",
    "percentil",
    "escore z",
    "hadlock",
    "peso fetal",
    "IG",
    "ultrassom",
  ],
  references: [
    "Hadlock FP, et al. Estimating fetal age: Computer-assisted analysis of multiple fetal growth parameters. Radiology 1984",
    "Hadlock FP, et al. In utero analysis of fetal growth: a sonographic weight standard. Radiology 1991",
    "Roberts AW, et al. Revisiting the Hadlock 1991 population reference for estimated fetal weight. AJOG 2025",
    "FEBRASGO. Protocolo Febrasgo Obstetrícia nº 43: Ultrassonografia obstétrica do terceiro trimestre. Femina 2025",
    "ISUOG Practice Guidelines: ultrasound assessment of fetal biometry and growth. Ultrasound Obstet Gynecol 2019",
  ],
};
