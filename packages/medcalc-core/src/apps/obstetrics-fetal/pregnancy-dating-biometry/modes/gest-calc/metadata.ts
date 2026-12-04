import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "gest-calc",
  name: "MedCalc Gestacional",
  category: "obstetrics-fetal",
  description: "Calculadora gestacional para idade gestacional e DPP",
  version: "2.10.0",
  references: [
    "FEBRASGO. Protocolo Febrasgo Obstetrícia nº 43: Ultrassonografia obstétrica do terceiro trimestre. Femina 2025",
    "ACOG Committee Opinion No. 700: Methods for Estimating the Due Date (2017, reaffirmed 2025)",
    "Ministério da Saúde: nota metodológica C3 — cuidado na gestação e puerpério (2025)",
  ],
  tags: [
    "obstetrícia",
    "idade gestacional",
    "idade gestacional pela dum",
    "idade gestacional pela usg",
    "datação",
    "pré-natal",
    "DUM",
    "USG",
  ],
};
