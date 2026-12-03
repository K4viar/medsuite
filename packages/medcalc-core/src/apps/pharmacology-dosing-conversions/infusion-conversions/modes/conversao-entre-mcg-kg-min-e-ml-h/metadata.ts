import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "conversao-entre-mcg-kg-min-e-ml-h",
  name: "Dose prescrita ↔ mL/h (mcg/kg/min)",
  category: "pharmacology-dosing-conversions",
  description: "Conversão bidirecional entre dose em mcg/kg/min e velocidade em mL/h",
  version: "1.1.1",
  references: [
    "IWK Health. Continuous Infusion Rate Calculation Guide: https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf",
    "EBSERH/HU-UFS. Guia farmacoterapêutico (taxa de infusão e conversões de unidades): https://www.gov.br/ebserh-intensifica-assistencia-a-distancia-como-estrategia-de-combate-a-cov/pt-br/hospitais-universitarios/regiao-nordeste/hu-ufs/saude/setor-de-farmacia-hospitalar/guia-farmacoterapeutico-hu-ufs-2aed_compressed.pdf",
    "Equação dimensional: mL/h = dose (mcg/kg/min) × peso (kg) × 60 ÷ concentração (mcg/mL).",
  ],
  tags: [
    "dose prescrita para mL/h",
    "concentração da infusão",
    "mcg kg min",
    "ml h",
    "bomba infusora",
    "infusão contínua",
    "dose por peso",
    "cálculo de infusão bi mcg kg min",
    "uso pediátrico",
    "whitebook",
  ],
};
