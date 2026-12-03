import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "alvarado-apendicite",
  name: "Escore de Alvarado",
  category: "emergency-trauma",
  description: "MANTRELS para apoio à estratificação de pacientes com suspeita de apendicite aguda",
  version: "2.1.0",
  references: [
    "Alvarado A. Ann Emerg Med. 1986;15(5):557-564. DOI: 10.1016/S0196-0644(86)80993-3",
    "Ohle R, et al. BMC Med. 2011;9:139. DOI: 10.1186/1741-7015-9-139",
    "Di Saverio S, et al. World J Emerg Surg. 2020;15:27. DOI: 10.1186/s13017-020-00306-3",
    "Podda M, et al. JAMA Surg. 2026;161(3):283-295. DOI: 10.1001/jamasurg.2025.6218",
  ],
  tags: ["apendicite", "alvarado", "mantrels", "dor abdominal", "emergência", "cirurgia"],
};
