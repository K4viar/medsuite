import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "has-bled",
  name: "Escore HAS-BLED",
  category: "cardiovascular",
  description:
    "Risco hemorrágico na fibrilação atrial, com limiar ≥3 e foco nos fatores modificáveis",
  version: "1.1.0",
  references: [
    "Pisters R, et al. Chest. 2010;138(5):1093-1100. DOI: 10.1378/chest.10-0134",
    "Cintra FD, et al. Diretriz Brasileira de Fibrilação Atrial – 2025. Arq Bras Cardiol. 2025;122(9):e20250618. DOI: 10.36660/abc.20250618",
    "Van Gelder IC, et al. 2024 ESC Guidelines for the management of atrial fibrillation. Eur Heart J. 2024;45(36):3314-3414. DOI: 10.1093/eurheartj/ehae176",
    "Joglar JA, et al. 2023 ACC/AHA/ACCP/HRS Guideline for the Diagnosis and Management of Atrial Fibrillation. Circulation. 2024;149:e1-e156. DOI: 10.1161/CIR.0000000000001193",
  ],
  tags: ["fibrilação atrial", "risco hemorrágico", "has-bled", "anticoagulação", "cardiologia"],
};
