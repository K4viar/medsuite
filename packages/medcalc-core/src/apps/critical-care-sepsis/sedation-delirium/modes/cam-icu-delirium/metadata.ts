import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "cam-icu-delirium",
  name: "CAM-ICU",
  category: "critical-care-sepsis",
  description: "Algoritmo CAM-ICU para triagem de delirium em pacientes críticos",
  version: "1.2.0",
  references: [
    "Ely EW, et al. JAMA. 2001;286(21):2703-2710. DOI: 10.1001/jama.286.21.2703",
    "Gusmao-Flores D, et al. Validity and reliability of the Brazilian-Portuguese CAM-ICU. Clinics. 2011;66(11):1917-1922. doi:10.1590/S1807-59322011001100011.",
    "Brasil. Ministério da Saúde. Jornada do cuidado interdisciplinar ao paciente com síndrome pós-terapia intensiva. 2026.",
    "Lewis K, Balas MC, Stollings JL, et al. Focused update to SCCM PADIS guidelines. Crit Care Med. 2025;53(3):e711-e727.",
  ],
  tags: ["cam-icu", "delirium", "confusão", "uti", "inatenção", "whitebook"],
};
