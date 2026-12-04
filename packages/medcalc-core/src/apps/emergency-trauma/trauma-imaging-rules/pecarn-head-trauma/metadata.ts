import type { CalculatorMetadata } from "../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "pecarn-head-trauma",
  name: "PECARN · TC no TCE pediátrico",
  category: "emergency-trauma",
  description:
    "Estratifica o risco de TCE clinicamente importante e apoia a decisão de TC em menores de 18 anos.",
  version: "1.1.0",
  references: [
    "Kuppermann N et al. Lancet. 2009;374:1160–1170.",
    "HU-UFGD/Ebserh. Traumatismo cranioencefálico em pediatria: condutas médicas (PRT.UTIP.006).",
  ],
  tags: [
    "PECARN",
    "TCE pediátrico",
    "TC de crânio",
    "trauma craniano",
    "traumatismo cranioencefálico",
  ],
};
