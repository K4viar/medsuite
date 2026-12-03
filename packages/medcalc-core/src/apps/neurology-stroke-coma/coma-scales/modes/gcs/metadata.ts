import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "gcs",
  name: "Escala de Coma de Glasgow",
  category: "neurology-stroke-coma",
  description:
    "GCS adulto com E/V/M explícitos, componentes NT e total apenas quando todo o exame é testável",
  version: "1.1.0",
  references: [
    "Teasdale G, Jennett B. Lancet. 1974;2(7872):81-84. DOI: 10.1016/S0140-6736(74)91639-0",
    "Teasdale G, et al. Lancet Neurol. 2014;13(8):844-854. DOI: 10.1016/S1474-4422(14)70120-6",
    "University of Glasgow. Glasgow Structured Approach to Assessment of the GCS (accessed 2026).",
    "NICE. Head injury: assessment and early management (NG232), 2023.",
    "Brasil, Ministério da Saúde. Linha de Cuidado do AVC no Adulto: Escala de Coma de Glasgow.",
  ],
  tags: ["gcs", "glasgow", "neurologia", "trauma", "terapia intensiva", "emergência"],
};
