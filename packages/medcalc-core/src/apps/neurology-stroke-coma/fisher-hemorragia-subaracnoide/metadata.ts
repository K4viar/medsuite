import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "fisher-hemorragia-subaracnoide",
  name: "Escala de Fisher",
  category: "neurology-stroke-coma",
  description: "Fisher clássico e modificado para hemorragia subaracnoidea na TC",
  version: "1.1.0",
  references: [
    "Fisher CM, et al. Neurosurgery. 1980;6(1):1-9. DOI: 10.1227/00006123-198001000-00001",
    "Frontera JA et al. The modified Fisher scale. Neurosurgery 59:21–27 (2006), tabela 1. DOI: 10.1227/01.NEU.0000243277.86222.6C",
    "Hoh BL, et al. AHA/ASA Guideline for aneurysmal subarachnoid hemorrhage. Stroke. 2023;54:e314-e370. DOI: 10.1161/STR.0000000000000436",
  ],
  tags: ["fisher", "hemorragia subaracnoide", "hsa", "vasoespasmo", "neurologia", "whitebook"],
};
