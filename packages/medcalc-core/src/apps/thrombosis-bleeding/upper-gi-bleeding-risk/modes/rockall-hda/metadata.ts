import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "rockall-hda",
  name: "Escore de Rockall",
  category: "thrombosis-bleeding",
  description:
    "Prognóstico na hemorragia digestiva alta, com etapas pré-endoscópica e completa explícitas",
  version: "2.0.1",
  references: [
    "Rockall TA, et al. Gut. 1996;38(3):316-321. DOI: 10.1136/gut.38.3.316",
    "NICE CG141: Acute upper gastrointestinal bleeding in over 16s (2012, updated).",
    "Gralnek IM, et al. Endoscopy. 2021;53(3):300-332. DOI: 10.1055/a-1369-5274",
    "Enns RA, et al. World J Gastroenterol. 2006;12(48):7779-7785, Table 2. DOI: 10.3748/wjg.v12.i48.7779",
    "NICE CG141. Acute upper gastrointestinal bleeding: full guideline, Table 8.",
  ],
  tags: [
    "hda",
    "hemorragia digestiva alta",
    "rockall",
    "sangramento digestivo",
    "endoscopia",
    "emergência",
  ],
};
