import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "infusao-bi-mg-kg-hour",
  name: "Infusão (BI) em mg/kg/h",
  category: "pharmacology-dosing-conversions",
  description:
    "Conversão pediátrica entre dose em mg/kg/h e velocidade da bomba de infusão em mL/h",
  version: "1.1.1",
  references: [
    "Equação dimensional: mL/h = dose (mg/kg/h) × peso (kg) ÷ concentração (mg/mL).",
    "IWK Health. Continuous Infusion Rate Calculation Guide: https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf",
    "EBSERH/HU-UFS. Guia farmacoterapêutico (taxa de infusão e conversões de unidades): https://www.gov.br/ebserh-intensifica-assistencia-a-distancia-como-estrategia-de-combate-a-cov/pt-br/hospitais-universitarios/regiao-nordeste/hu-ufs/saude/setor-de-farmacia-hospitalar/guia-farmacoterapeutico-hu-ufs-2aed_compressed.pdf",
  ],
  tags: [
    "cálculo de infusão bi mg kg hora",
    "infusão bi mg/kg/hora",
    "mg kg hora",
    "bomba infusora pediatria",
    "uso pediátrico",
    "whitebook",
  ],
};
