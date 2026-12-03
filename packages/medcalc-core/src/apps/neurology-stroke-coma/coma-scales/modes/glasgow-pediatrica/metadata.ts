import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "glasgow-pediatrica",
  name: "Escala de Glasgow Pediátrica",
  category: "neurology-stroke-coma",
  description:
    "GCS para 0–59 meses com descritores por idade, intubação/NT explícitos e total apenas completo",
  version: "1.3.1",
  references: [
    "Reilly PL, et al. Childs Nerv Syst. 1988;4(1):30-33. DOI: 10.1007/BF00274080",
    "Teasdale G, Jennett B. Lancet. 1974;2(7872):81-84. DOI: 10.1016/S0140-6736(74)91639-0",
    "Hospital Infantil Nossa Senhora da Glória/SESA-ES. Protocolo de manejo de TCE no pronto-socorro, 2026.",
    "NICE. Head injury: assessment and early management (NG232), 2023.",
  ],
  tags: [
    "glasgow pediatrico",
    "pediatrico glasgow",
    "glasgow pediátrica",
    "gcs pediátrico",
    "pediatria",
    "trauma pediátrico",
    "coma",
  ],
};
