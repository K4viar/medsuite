import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "chads-vasc",
  name: "CHA₂DS₂-VA (com VASc histórico)",
  category: "cardiovascular",
  description:
    "Decisão antitrombótica pelo CHA₂DS₂-VA da SBC 2025, preservando o CHA₂DS₂-VASc apenas como contexto histórico.",
  version: "2.0.0",
  references: [
    "Cintra FD, et al. Diretriz Brasileira de Fibrilação Atrial – 2025. Arq Bras Cardiol. 2025;122(9):e20250618. DOI: 10.36660/abc.20250618",
    "Van Gelder IC, et al. 2024 ESC Guidelines for the management of atrial fibrillation. Eur Heart J. 2024;45(36):3314-3414. DOI: 10.1093/eurheartj/ehae176",
    "Joglar JA, et al. 2023 ACC/AHA/ACCP/HRS Guideline for the Diagnosis and Management of Atrial Fibrillation. Circulation. 2024;149:e1-e156. DOI: 10.1161/CIR.0000000000001193",
    "Lip GYH, et al. Chest. 2010;137(2):263-272. DOI: 10.1378/chest.09-1584",
    "Friberg L, et al. Eur Heart J. 2012;33(12):1500-1510. DOI: 10.1093/eurheartj/ehr488",
  ],
  tags: [
    "chadsvasc",
    "cha2ds2vasc",
    "fibrilação atrial",
    "risco de AVC",
    "anticoagulação",
    "cha2ds2-va",
    "CHA₂DS₂-VA",
    "cha2ds2-vasc",
    "chads-vasc",
    "SBC 2025",
    "cardiologia",
  ],
};
