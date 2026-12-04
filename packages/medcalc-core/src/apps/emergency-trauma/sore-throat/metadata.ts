import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "sore-throat",
  name: "Dor de garganta",
  category: "emergency-trauma",
  description:
    "Centor, McIsaac e FeverPAIN com formulários e interpretações independentes para faringite",
  version: "2.0.0",
  references: [
    "Centor RM, et al. Med Decis Making. 1981;1(3):239-246. DOI: 10.1177/0272989X8100100304",
    "McIsaac WJ, et al. CMAJ. 1998;158(1):75-83. PMID: 9475915",
    "McIsaac WJ, et al. JAMA. 2004;291(13):1587-1595. DOI: 10.1001/jama.291.13.1587",
    "Fine AM, et al. Arch Intern Med. 2012;172(11):847-852. DOI: 10.1001/archinternmed.2012.950",
    "Little P, et al. BMJ. 2013;347:f5806. DOI: 10.1136/bmj.f5806",
    "NICE NG84: Sore throat (acute): antimicrobial prescribing. https://www.nice.org.uk/guidance/ng84/chapter/Recommendations",
    "Brasil. Ministério da Saúde. Caderno de Atenção Básica nº 28, faringite estreptocócica. 2012.",
    "HC-UFMG/Ebserh. Tratamento das principais síndromes infecciosas em pediatria. 2025.",
  ],
  tools: [
    {
      id: "centor",
      name: "Centor",
      description: "Critérios de Centor para faringite, com interpretação NICE NG84.",
      tags: ["centor", "faringite"],
      selection: "centor",
    },
    {
      id: "mcisaac",
      name: "McIsaac — Centor modificado",
      description: "Escore de faringite ajustado por idade, com interpretação própria.",
      tags: ["mcisaac", "centor modificado", "escore de centor modificado"],
      selection: "mcisaac",
    },
    {
      id: "feverpain",
      name: "FeverPAIN",
      description: "Cinco critérios de faringite, com interpretação NICE NG84.",
      tags: ["feverpain", "faringite"],
      selection: "feverpain",
    },
  ],
  tags: [
    "faringite",
    "centor",
    "centor modificado",
    "escore de centor modificado",
    "mcisaac",
    "feverpain",
    "antibiótico",
    "stewardship",
  ],
};
