import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { VteDiagnosticInput, VteDiagnosticResult } from "./schema";

export const fixtures: ClinicalFixture<VteDiagnosticInput, VteDiagnosticResult>[] = [
  {
    id: "age-adjusted-negative",
    label: "Age-adjusted D-dimer negative",
    input: {
      mode: "age-adjusted-d-dimer",
      pretestProbability: "low",
      ageYears: 74,
      dDimer: 730,
      dDimerUnit: "feu-ng-ml",
    },
    expected: {
      mode: "age-adjusted-d-dimer",
      threshold: 740,
      dDimer: 730,
      dDimerUnit: "feu-ng-ml",
      pretestProbability: "low",
      isApplicable: true,
      isBelowThreshold: true,
      interpretation: {
        severity: "low",
        summary: "D-dímero 730 ng/mL FEU; corte 740 ng/mL FEU.",
        recommendationLevel: "none",
        recommendations: [
          "Resultado abaixo do corte ajustado por idade dentro de uma estratégia de probabilidade baixa/intermediária.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Use D-dímero apenas em contexto de probabilidade pré-teste apropriada; anticoagulação, gestação, câncer, internação e pós-operatório podem alterar desempenho.",
          },
          {
            level: "info",
            message:
              "FEU costuma ser aproximadamente 2 vezes DDU; confirme a unidade do laboratório antes de aplicar cortes.",
          },
        ],
      },
    },
  },
  {
    id: "wells-unlikely",
    label: "wells-unlikely",
    input: {
      mode: "wells-pe",
      ageYears: 40,
      clinicalSignsDvt: false,
      peMostLikelyDiagnosis: true,
      heartRateGt100: false,
      immobilizationOrSurgery: false,
      previousDvtOrPe: false,
      hemoptysis: true,
      activeCancer: false,
    },
    expected: {
      mode: "wells-pe",
      score: 4,
      simplifiedProbability: "pe-unlikely",
      threeTierProbability: "moderate",
      interpretation: {
        severity: "moderate",
        summary: "Wells PE 4: TEP improvável.",
        recommendationLevel: "none",
        recommendations: ["Modelo em três níveis: moderate."],
        warnings: [
          {
            level: "info",
            message:
              "A regra não substitui julgamento clínico nem a estratégia diagnóstica institucional.",
          },
        ],
      },
    },
  },
  {
    id: "wells-likely",
    label: "wells-likely",
    input: {
      mode: "wells-pe",
      ageYears: 40,
      clinicalSignsDvt: true,
      peMostLikelyDiagnosis: true,
      heartRateGt100: true,
      immobilizationOrSurgery: false,
      previousDvtOrPe: false,
      hemoptysis: false,
      activeCancer: false,
    },
    expected: {
      mode: "wells-pe",
      score: 7.5,
      simplifiedProbability: "pe-likely",
      threeTierProbability: "high",
      interpretation: {
        severity: "high",
        summary: "Wells PE 7.5: TEP provável.",
        recommendationLevel: "consider",
        recommendations: ["Modelo em três níveis: high."],
        warnings: [
          {
            level: "info",
            message:
              "A regra não substitui julgamento clínico nem a estratégia diagnóstica institucional.",
          },
        ],
      },
    },
  },
  {
    id: "perc-negative",
    label: "perc-negative",
    input: {
      mode: "perc",
      ageYears: 40,
      lowClinicalProbability: true,
      heartRateLt100: true,
      oxygenSaturationGte95: true,
      noHemoptysis: true,
      noEstrogenUse: true,
      noPriorDvtOrPe: true,
      noUnilateralLegSwelling: true,
      noRecentSurgeryOrTrauma: true,
    },
    expected: {
      mode: "perc",
      criteriaNegativeCount: 8,
      isPercNegative: true,
      isApplicable: true,
      failedCriteria: [],
      interpretation: {
        severity: "low",
        summary: "PERC negativo.",
        recommendationLevel: "none",
        recommendations: [
          "Oito critérios negativos em paciente de baixa probabilidade sustentam não prosseguir D-dímero/imagem.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "PERC só se aplica quando a probabilidade pré-teste é <15% por julgamento clínico (por exemplo, Wells <2).",
          },
          {
            level: "info",
            message:
              "O aplicativo segue a AHA/ACC 2026 e considera cirurgia ou trauma com hospitalização nas últimas quatro semanas. O questionário de Kline de 2008 também incluía intubação endotraqueal sem internação. A derivação de 2004 usou anestesia geral. A Diretriz Brasileira de Dor Torácica 2025 informa o prazo de quatro semanas.",
          },
        ],
      },
    },
  },
  {
    id: "perc-not-applicable",
    label: "perc-not-applicable",
    input: {
      mode: "perc",
      ageYears: 40,
      lowClinicalProbability: false,
      heartRateLt100: true,
      oxygenSaturationGte95: true,
      noHemoptysis: true,
      noEstrogenUse: true,
      noPriorDvtOrPe: true,
      noUnilateralLegSwelling: true,
      noRecentSurgeryOrTrauma: true,
    },
    expected: {
      mode: "perc",
      criteriaNegativeCount: 8,
      isPercNegative: false,
      isApplicable: false,
      failedCriteria: [],
      interpretation: {
        severity: "moderate",
        summary: "PERC não aplicável fora de baixa probabilidade pré-teste.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Critério positivo ou aplicabilidade ausente exige estratégia diagnóstica convencional.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "PERC só se aplica quando a probabilidade pré-teste é <15% por julgamento clínico (por exemplo, Wells <2).",
          },
          {
            level: "info",
            message:
              "O aplicativo segue a AHA/ACC 2026 e considera cirurgia ou trauma com hospitalização nas últimas quatro semanas. O questionário de Kline de 2008 também incluía intubação endotraqueal sem internação. A derivação de 2004 usou anestesia geral. A Diretriz Brasileira de Dor Torácica 2025 informa o prazo de quatro semanas.",
          },
        ],
      },
    },
  },
];
