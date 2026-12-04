import type { ClinicalFixture } from "../../../../../shared/clinical/index";
import type { HasBledInput, HasBledResult } from "./schema";

const NOTE =
  "SBC 2025: o HAS-BLED pode auxiliar a identificar fatores modificáveis; ≥3 indica alto risco, mas a estimativa de sangramento isolada não deve guiar a decisão antitrombótica.";

export const fixtures: ClinicalFixture<HasBledInput, HasBledResult>[] = [
  {
    id: "has-bled-low-risk",
    label: "Low risk",
    description: "Paciente sem fatores positivos.",
    input: {
      hypertension: false,
      abnormalRenalFunction: false,
      abnormalLiverFunction: false,
      priorStroke: false,
      bleedingHistoryOrPredisposition: false,
      labileInr: false,
      ageOver65: false,
      drugsPredisposingBleeding: false,
      alcoholUse: false,
    },
    expected: {
      score: 0,
      riskLevel: "low",
      annualBleedingRisk: "~1,13% ao ano",
      contributingFactors: [],
      interpretation: {
        severity: "low",
        summary: "0: abaixo do limiar de alto risco",
        recommendationLevel: "consider",
        recommendations: [
          "Nenhum fator do HAS-BLED foi identificado; manter reavaliação periódica porque o risco hemorrágico é dinâmico.",
        ],
        warnings: [{ level: "info", message: NOTE }],
      },
    },
  },
  {
    id: "has-bled-boundary-risk",
    label: "Intermediate boundary risk",
    description: "Paciente no ponto de corte intermediário (score 2).",
    input: {
      hypertension: true,
      abnormalRenalFunction: false,
      abnormalLiverFunction: false,
      priorStroke: false,
      bleedingHistoryOrPredisposition: false,
      labileInr: false,
      ageOver65: true,
      drugsPredisposingBleeding: false,
      alcoholUse: false,
    },
    expected: {
      score: 2,
      riskLevel: "moderate",
      annualBleedingRisk: "~1,88% ao ano",
      contributingFactors: ["Hipertensão", "Idade > 65 anos"],
      interpretation: {
        severity: "moderate",
        summary: "1–2: abaixo do limiar de alto risco",
        recommendationLevel: "consider",
        recommendations: [
          "Há fatores de risco abaixo do limiar de alto risco; rever os modificáveis e reavaliar periodicamente.",
        ],
        warnings: [{ level: "info", message: NOTE }],
      },
    },
  },
  {
    id: "has-bled-high-risk",
    label: "High risk",
    description: "Paciente com score elevado e múltiplos fatores.",
    input: {
      hypertension: true,
      abnormalRenalFunction: false,
      abnormalLiverFunction: false,
      priorStroke: true,
      bleedingHistoryOrPredisposition: false,
      labileInr: false,
      ageOver65: true,
      drugsPredisposingBleeding: false,
      alcoholUse: false,
    },
    expected: {
      score: 3,
      riskLevel: "high",
      annualBleedingRisk: "~3,74% ao ano",
      contributingFactors: ["Hipertensão", "AVC prévio", "Idade > 65 anos"],
      interpretation: {
        severity: "high",
        summary: "≥3: alto risco pela SBC 2025",
        recommendationLevel: "recommend",
        recommendations: [
          "Alto risco hemorrágico. Revisar fatores modificáveis, intensificar seguimento e não usar o escore isoladamente para decidir contra anticoagulação.",
        ],
        warnings: [{ level: "caution", message: NOTE }],
      },
    },
  },
];
