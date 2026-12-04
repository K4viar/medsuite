import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "glasgow-com-resposta-pupilar",
  name: "Glasgow com Resposta Pupilar",
  category: "neurology-stroke-coma",
  description:
    "GCS-P prognóstico para adultos com TCE: GCS testável menos pupilas não reagentes, sem imputar NT",
  version: "1.2.0",
  references: [
    "Brennan PM, et al. J Neurosurg. 2018;128(6):1612-1620. DOI: 10.3171/2017.12.JNS172780",
    "Teasdale G, Jennett B. Lancet. 1974;2(7872):81-84. DOI: 10.1016/S0140-6736(74)91639-0",
    "University of Glasgow. GCS-Pupils score and GCS-PA prognostic charts (accessed 2026).",
    "Brasil, Ministério da Saúde. Linha de Cuidado do AVC no Adulto: Escala de Coma de Glasgow.",
  ],
  tags: ["glasgow", "gcs", "gcs-p", "resposta pupilar", "pupilas", "neurologia", "trauma"],
};
