import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "cpis-pneumonia-hospitalar",
  name: "Escore CPIS (PAV em paciente ventilado)",
  category: "respiratory-oxygenation",
  description:
    "Escore legado de apoio na suspeita de pneumonia associada à ventilação; não confirma nem exclui PAV",
  version: "1.3.0",
  references: [
    "Pugin J, et al. Am Rev Respir Dis. 1991;143(5 Pt 1):1121-1129. doi:10.1164/ajrccm/143.5_Pt_1.1121.",
    "Kalil AC, et al. Clin Infect Dis. 2016;63(5):e61-e111. doi:10.1093/cid/ciw353.",
    "Anvisa. Nota Técnica GVIMS/GGTES/DIRE3 nº 03/2026.",
  ],
  tags: [
    "cpis",
    "pneumonia hospitalar",
    "pav",
    "vap",
    "pneumonia associada à ventilação",
    "whitebook",
  ],
};
