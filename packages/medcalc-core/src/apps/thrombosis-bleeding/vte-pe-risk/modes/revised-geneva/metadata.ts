import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "revised-geneva",
  name: "Genebra revisado e simplificado",
  category: "thrombosis-bleeding",
  description:
    "Probabilidade pré-teste de TEP em duas ou três faixas, nas versões revisada e simplificada.",
  version: "1.1.0",
  references: [
    "Le Gal G et al. Ann Intern Med. 2006;144:165–171.",
    "Klok FA et al. Arch Intern Med. 2008;168:2131–2136.",
    "2019 ESC Guidelines for the diagnosis and management of acute pulmonary embolism. Eur Heart J. 2020;41:543–603.",
    "Diretriz Conjunta sobre Tromboembolismo Venoso. Arq Bras Cardiol. 2022;118:797–857.",
  ],
  tags: [
    "Genebra",
    "Geneva",
    "Escore de Genebra revisado",
    "Escore de Geneva simplificado",
    "TEP probabilidade pré-teste",
  ],
};
