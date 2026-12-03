import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "euroscore-ii-european-system-for-cardiac-operative-risk-evaluation",
  name: "EuroSCORE II",
  category: "perioperative-anesthesia",
  description:
    "Estima mortalidade hospitalar após cirurgia cardíaca aberta adulta pelo EuroSCORE II",
  version: "1.1.0",
  references: [
    "Nashef SAM, et al. EuroSCORE II. Eur J Cardiothorac Surg. 2012;41(4):734-745. DOI:10.1093/ejcts/ezs043. https://doi.org/10.1093/ejcts/ezs043",
    "Royal Papworth Hospital. EuroSCORE II calculator (modelo e definições operacionais). https://www.euroscore.org/index.php?id=17&lang=en",
    "Mejia OAV, et al. Validation and quality measurements for STS, EuroSCORE II and a regional risk model in Brazilian patients. PLoS One. 2020;15(9):e0238737. https://doi.org/10.1371/journal.pone.0238737",
    "Wolf PJW, Amato VL. Assessment of EuroSCORE II and STS Score Performance in Isolated CABG in São Paulo. Braz J Cardiovasc Surg. 2024;39(5):e20230282. https://doi.org/10.21470/1678-9741-2023-0282",
    "ESC/EACTS. 2025 Guidelines for the management of valvular heart disease. Eur J Cardiothorac Surg. 2025;67(8):ezaf276. https://doi.org/10.1093/ejcts/ezaf276",
  ],
  tags: [
    "euroscore ii",
    "european system for cardiac operative risk evaluation",
    "cirurgia cardíaca",
    "mortalidade operatória",
    "whitebook",
  ],
};
