import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "saps-ii-gravidade-em-cti",
  name: "SAPS II (Gravidade em CTI)",
  category: "critical-care-sepsis",
  description: "Calcula SAPS II com os piores valores das primeiras 24 h e Glasgow pré-sedação",
  version: "1.2.0",
  references: [
    "Le Gall JR, Lemeshow S, Saulnier F. A new Simplified Acute Physiology Score (SAPS II) based on a European/North American multicenter study. JAMA. 1993;270(24):2957-2963. doi:10.1001/jama.1993.03510240069035.",
    "JAMA. Errors in Tables. 1994;271(17):1321. doi:10.1001/jama.1994.03510410033028 (correção da terminologia CPAP).",
    "Brasil. Anvisa. RDC nº 7, de 24 de fevereiro de 2010, art. 48: requisitos mínimos para funcionamento de UTIs.",
    "Kamel T, Boulain T. Augmenting the Simplified Acute Physiology Score II for intensive care unit mortality prediction and benchmarking: a French nationwide study. Crit Care. 2026;30:186. doi:10.1186/s13054-026-05948-4.",
    "Secretaria de Saúde do Distrito Federal. Edital retificado nº 05/2024: exemplo operacional contemporâneo de mortalidade padronizada por SAPS 3.",
  ],
  tags: [
    "saps ii",
    "simplified acute physiology score",
    "cti",
    "uti",
    "gravidade",
    "mortalidade hospitalar",
    "whitebook",
  ],
};
