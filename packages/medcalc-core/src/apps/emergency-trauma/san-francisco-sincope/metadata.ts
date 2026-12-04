import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "san-francisco-sincope",
  name: "Escore de San Francisco (Síncope)",
  category: "emergency-trauma",
  description: "Critérios CHESS para risco de desfecho grave em 7 dias após síncope",
  version: "1.1.0",
  references: [
    "Quinn JV, et al. Ann Emerg Med. 2004;43(2):224-232. DOI: 10.1016/S0196-0644(03)00823-0",
    "Quinn J, et al. Ann Emerg Med. 2006;47(5):448-454. DOI: 10.1016/j.annemergmed.2005.11.019",
    "Sun BC, et al. Ann Emerg Med. 2007;49(4):420-427. DOI: 10.1016/j.annemergmed.2006.11.012",
  ],
  tags: ["san francisco", "san francisco syncope", "síncope", "sincope", "chess", "whitebook"],
};
