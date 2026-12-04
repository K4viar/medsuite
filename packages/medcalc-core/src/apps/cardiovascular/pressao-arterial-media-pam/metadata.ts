import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "pressao-arterial-media-pam",
  name: "Pressão arterial média",
  category: "cardiovascular",
  description:
    "Estimativa indireta da PAM a partir da sistólica e diastólica, com limitações e contexto hemodinâmico",
  version: "1.2.0",
  references: [
    "Society of Critical Care Medicine and European Society of Intensive Care Medicine. Surviving Sepsis Campaign 2026, recomendações de pressão arterial média inicial.",
    "Muntner P, et al. Measurement of Blood Pressure in Humans: A Scientific Statement From the American Heart Association. Hypertension. 2019;73:e35-e66. doi:10.1161/HYP.0000000000000087.",
    "Razminia M, et al. Validation of a new formula for mean arterial pressure calculation. Catheter Cardiovasc Interv. 2004;63:419-425. doi:10.1002/ccd.20217.",
    "HU-UFSC/Ebserh. Protocolo de Sepse Adulto PS.PRT.COSEP.0002/24. Emissão: 29/08/2024.",
    "Evans L, et al. Surviving Sepsis Campaign: International Guidelines for Management of Sepsis and Septic Shock 2021.",
    "Monnet X, et al. ESICM guidelines on circulatory shock and hemodynamic monitoring 2025. doi:10.1007/s00134-025-08137-z.",
  ],
  tags: ["pam", "pressão arterial média", "map", "pressão arterial", "hemodinâmica"],
};
