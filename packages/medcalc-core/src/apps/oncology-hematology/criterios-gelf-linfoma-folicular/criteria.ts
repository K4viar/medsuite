import type { GelfInput } from "./schema";

export type GelfCriterion = {
  key: keyof GelfInput;
  label: string;
  helper: string;
};

export const gelfCriteria: readonly GelfCriterion[] = [
  {
    key: "hasAnyMassGreaterThan7Cm",
    label: "Massa nodal/extranodal >7 cm",
    helper: "Qualquer massa nodal ou extranodal com maior diâmetro acima de 7 cm.",
  },
  {
    key: "hasAtLeastThreeNodalSitesGreaterThan3Cm",
    label: ">=3 áreas nodais distintas, cada uma >3 cm",
    helper: "Pelo menos três áreas nodais distintas, cada uma com diâmetro acima de 3 cm.",
  },
  {
    key: "hasBsymptoms",
    label: "Sintomas B",
    helper:
      "Febre inexplicada >38 °C, sudorese noturna profusa ou perda inexplicada >10% do peso em 6 meses.",
  },
  {
    key: "hasSymptomaticSplenomegaly",
    label: "Esplenomegalia sintomática",
    helper:
      "Aumento do baço relacionado ao linfoma com sintomas ou complicação clínica atribuível.",
  },
  {
    key: "hasCompressionOrOrganThreat",
    label: "Compressão/comprometimento de órgão",
    helper:
      "Compressão pelo tumor com ameaça funcional (por exemplo, ureteral, orbital ou gastrointestinal).",
  },
  {
    key: "hasPleuralOrPeritonealEffusion",
    label: "Derrame pleural/peritoneal",
    helper: "Derrame seroso pleural ou peritoneal, independentemente do conteúdo celular.",
  },
  {
    key: "hasLeukemicPhase",
    label: "Fase leucêmica: >5 x 10^9/L células malignas circulantes",
    helper:
      "Mais de 5 x 10^9/L de células malignas circulantes; não é a contagem total de leucócitos.",
  },
  {
    key: "hasCytopenia",
    label: "Citopenia: neutrófilos <1 ou plaquetas <100 x 10^9/L",
    helper:
      "Neutrófilos <1 x 10^9/L ou plaquetas <100 x 10^9/L, atribuídos ao linfoma quando possível.",
  },
  {
    key: "hasElevatedLdhOrBeta2Microglobulin",
    label: "LDH ou beta-2-microglobulina acima do normal",
    helper: "LDH ou beta-2-microglobulina acima do limite superior da normalidade do laboratório.",
  },
];
