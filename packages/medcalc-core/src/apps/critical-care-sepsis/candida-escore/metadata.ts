import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "candida-escore",
  name: "Candida Escore",
  category: "critical-care-sepsis",
  description:
    "Calcula o Candida score arredondado em adultos não neutropênicos após pelo menos 7 dias de UTI e avaliação prospectiva de colonização",
  version: "1.3.0",
  references: [
    "León C, et al. Crit Care Med. 2006;34(3):730-737. doi:10.1097/01.CCM.0000202208.37364.7D.",
    "León C, et al. Crit Care Med. 2009;37(5):1624-1633. doi:10.1097/CCM.0b013e31819daa14.",
    "Cornely OA, et al. Global guideline for candidiasis. Lancet Infect Dis. 2025;25(5):e280-e293. doi:10.1016/S1473-3099(24)00749-7.",
    "Epelbaum O, et al. Official ATS guideline. Am J Respir Crit Care Med. 2025;211(1):34-53. doi:10.1164/rccm.202410-2045ST.",
    "ESICM/SCCM. Surviving Sepsis Campaign: international guidelines 2026. doi:10.1007/s00134-026-08361-1.",
    "Ebserh HC-UFMG. Diagnóstico e manejo das infecções fúngicas oportunistas invasivas. PRT.UVS.191, versão 02, 2025.",
  ],
  tags: ["candida score", "candida escore", "candidíase invasiva", "uti", "whitebook"],
};
