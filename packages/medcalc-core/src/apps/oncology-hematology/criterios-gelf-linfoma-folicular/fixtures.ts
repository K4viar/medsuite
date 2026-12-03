import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { GelfInput, GelfResult } from "./schema";

const noCriteriaInput: GelfInput = {
  hasAnyMassGreaterThan7Cm: false,
  hasAtLeastThreeNodalSitesGreaterThan3Cm: false,
  hasBsymptoms: false,
  hasSymptomaticSplenomegaly: false,
  hasCompressionOrOrganThreat: false,
  hasPleuralOrPeritonealEffusion: false,
  hasLeukemicPhase: false,
  hasCytopenia: false,
  hasElevatedLdhOrBeta2Microglobulin: false,
};

export const fixtures: ClinicalFixture<GelfInput, GelfResult>[] = [
  {
    id: "high-tumor-burden",
    label: "Massa volumosa e sintomas B",
    input: { ...noCriteriaInput, hasAnyMassGreaterThan7Cm: true, hasBsymptoms: true },
    expected: {
      title: "Critérios GELF",
      value: "alto volume tumoral",
      tone: "warning",
      criteriaCount: 2,
      hasHighTumorBurden: true,
      metrics: [{ label: "Critérios presentes", value: 2 }],
      breakdown: [
        { label: "Massa nodal/extranodal >7 cm", value: "sim", points: 1 },
        { label: ">=3 áreas nodais distintas, cada uma >3 cm", value: "não", points: 0 },
        { label: "Sintomas B", value: "sim", points: 1 },
        { label: "Esplenomegalia sintomática", value: "não", points: 0 },
        { label: "Compressão/comprometimento de órgão", value: "não", points: 0 },
        { label: "Derrame pleural/peritoneal", value: "não", points: 0 },
        {
          label: "Fase leucêmica: >5 x 10^9/L células malignas circulantes",
          value: "não",
          points: 0,
        },
        { label: "Citopenia: neutrófilos <1 ou plaquetas <100 x 10^9/L", value: "não", points: 0 },
        { label: "LDH ou beta-2-microglobulina acima do normal", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "moderate",
        summary: "2 critério(s) GELF presente(s): alta carga tumoral.",
        recommendationLevel: "recommend",
        recommendations: [
          "Use o resultado para discutir tratamento sistêmico com hematologia; não é uma indicação automática de tratamento.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "GELF rastreia carga tumoral e não substitui estadiamento, avaliação hematológica, confirmação de transformação histológica ou julgamento clínico.",
          },
          {
            level: "info",
            message:
              "Cada item deve ser confirmado por história, exame, imagem ou laboratório apropriado; não marque “Não” quando o domínio não tiver sido avaliado.",
          },
        ],
      },
    },
  },
  {
    id: "low-tumor-burden",
    label: "Sem critério GELF",
    input: noCriteriaInput,
    expected: {
      title: "Critérios GELF",
      value: "sem critério GELF",
      tone: "success",
      criteriaCount: 0,
      hasHighTumorBurden: false,
      metrics: [{ label: "Critérios presentes", value: 0 }],
      breakdown: [
        { label: "Massa nodal/extranodal >7 cm", value: "não", points: 0 },
        { label: ">=3 áreas nodais distintas, cada uma >3 cm", value: "não", points: 0 },
        { label: "Sintomas B", value: "não", points: 0 },
        { label: "Esplenomegalia sintomática", value: "não", points: 0 },
        { label: "Compressão/comprometimento de órgão", value: "não", points: 0 },
        { label: "Derrame pleural/peritoneal", value: "não", points: 0 },
        {
          label: "Fase leucêmica: >5 x 10^9/L células malignas circulantes",
          value: "não",
          points: 0,
        },
        { label: "Citopenia: neutrófilos <1 ou plaquetas <100 x 10^9/L", value: "não", points: 0 },
        { label: "LDH ou beta-2-microglobulina acima do normal", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "low",
        summary: "Nenhum critério GELF de alta carga tumoral identificado.",
        recommendationLevel: "consider",
        recommendations: [
          "Integre estádio, sintomas, ritmo de progressão, histologia e preferência do paciente antes de considerar observação.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "GELF rastreia carga tumoral e não substitui estadiamento, avaliação hematológica, confirmação de transformação histológica ou julgamento clínico.",
          },
          {
            level: "info",
            message:
              "Cada item deve ser confirmado por história, exame, imagem ou laboratório apropriado; não marque “Não” quando o domínio não tiver sido avaliado.",
          },
        ],
      },
    },
  },
];

export const gelfNoCriteriaInput = noCriteriaInput;
