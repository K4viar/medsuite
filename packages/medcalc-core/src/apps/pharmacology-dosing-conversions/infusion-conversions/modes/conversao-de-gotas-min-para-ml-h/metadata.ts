import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "conversao-de-gotas-min-para-ml-h",
  name: "Gotas/min ↔ mL/h",
  category: "pharmacology-dosing-conversions",
  description:
    "Conversão dimensional bidirecional entre gotas por minuto e mL por hora pelo fator do equipo",
  version: "1.1.0",
  references: [
    "Ministério da Saúde (Brasil). Fundamentos de Enfermagem (PROFAE), capítulo de cálculo de gotejamento: https://bvsms.saude.gov.br/bvs/publicacoes/profae/fundamentos_enfermagem.pdf",
    "EBSERH/HU-UFS. Guia farmacoterapêutico (equações de taxa de infusão e gotas/min): https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf",
    "Equações dimensionais: mL/h = gotas/min × 60 ÷ fator do equipo (gotas/mL); gotas/min = mL/h × fator do equipo ÷ 60.",
  ],
  tags: ["gotas por minuto", "ml por hora", "bomba infusora", "equipo", "infusão", "whitebook"],
};
