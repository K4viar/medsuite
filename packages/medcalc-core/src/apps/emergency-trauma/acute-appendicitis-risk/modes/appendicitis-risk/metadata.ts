import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "appendicitis-risk",
  name: "AIR Score (apendicite)",
  category: "emergency-trauma",
  description:
    "AIR Score revisado para apoio à estratificação de pacientes com suspeita de apendicite aguda",
  version: "1.1.0",
  references: [
    "Andersson M, Andersson RE. World J Surg. 2008;32(8):1843-1849. DOI: 10.1007/s00268-008-9649-y",
    "Andersson M, Kolodziej B, Andersson RE. World J Surg. 2021;45:2081-2091. DOI: 10.1007/s00268-021-06042-2",
    "Andersson RE, Stark J. World J Emerg Surg. 2025;20:12. DOI: 10.1186/s13017-025-00582-x",
    "Di Saverio S, et al. World J Emerg Surg. 2020;15:27. DOI: 10.1186/s13017-020-00306-3",
    "Podda M, et al. JAMA Surg. 2026;161(3):283-295. DOI: 10.1001/jamasurg.2025.6218",
    "Deboni VS, et al. Arq Bras Cir Dig. 2022;35:e1686. DOI: 10.1590/0102-672020220002e1686",
  ],
  tags: ["apendicite", "air score", "dor abdominal", "emergência", "cirurgia"],
};
