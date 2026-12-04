import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { ChadsVascInput, ChadsVascResult } from "./schema";

const GENERAL_WARNING =
  "A decisão baseada no CHA₂DS₂-VA deve considerar elegibilidade, risco hemorrágico, preferências e reavaliação periódica.";
const INDEPENDENT_INDICATIONS_WARNING =
  "O escore não substitui indicações independentes de anticoagulação; a SBC 2025 recomenda anticoagulação na FA associada a cardiomiopatia hipertrófica, amiloidose cardíaca ou hipertireoidismo, independentemente da pontuação.";
const ACC_DIVERGENCE_WARNING =
  "Divergência internacional: a diretriz ACC/AHA/ACCP/HRS 2023 mantém o CHA₂DS₂-VASc e ancora a anticoagulação no risco anual (≥2%/ano, exemplificado por ≥2 em homens e ≥3 em mulheres). Não misture os limiares dos dois modelos.";
const FEMALE_WARNING =
  "Sexo feminino soma 1 ponto apenas no CHA₂DS₂-VASc histórico e não altera o CHA₂DS₂-VA nem a recomendação SBC 2025.";
const NO_ANTITHROMBOTIC_RECOMMENDATION =
  "Não indicar terapia antitrombótica para prevenção de eventos embólicos com base neste escore, salvo indicação clínica independente.";
const CONSIDER_OAC_RECOMMENDATION =
  "A anticoagulação oral pode ser instituída após individualizar benefício clínico, risco de sangramento, apresentação da FA e preferência do paciente.";
const RECOMMEND_OAC_RECOMMENDATION =
  "Anticoagulação oral é recomendada para prevenção tromboembólica quando o paciente for elegível; confirme contraindicações, escolha e dose do anticoagulante.";

function historicalWarning(vascScore: number, vaScore: number): string {
  return `CHA₂DS₂-VASc ${vascScore} e as estimativas percentuais exibidas são contexto histórico; não definem a recomendação atual, que usa CHA₂DS₂-VA ${vaScore}.`;
}

export const fixtures: ClinicalFixture<ChadsVascInput, ChadsVascResult>[] = [
  {
    id: "chads-va-score-0",
    label: "CHA2DS2-VA 0",
    description: "Homem sem fatores pontuantes; não indicar antitrombótico pelo escore.",
    input: {
      congestiveHeartFailure: false,
      hypertension: false,
      ageGroup: "<65",
      diabetes: false,
      vascularDisease: false,
      strokeTia: false,
      sex: "male",
    },
    expected: {
      cha2ds2VaScore: 0,
      score: 0,
      riskLevel: "low",
      recommendationLevel: "none",
      strokeRisk: 0.2,
      thromboembolismRisk: 0.3,
      breakdown: {
        congestiveHeartFailure: 0,
        hypertension: 0,
        age75plus: 0,
        age65to74: 0,
        diabetes: 0,
        vascularDisease: 0,
        strokeTia: 0,
        female: 0,
      },
      activeFactorKeys: [],
      cha2ds2VaActiveFactorKeys: [],
      treatmentThreshold: "va-0",
      femaleSexOnly: false,
      interpretation: {
        severity: "low",
        summary: "CHA₂DS₂-VA 0: baixo risco tromboembólico",
        recommendationLevel: "none",
        recommendations: [NO_ANTITHROMBOTIC_RECOMMENDATION],
        warnings: [
          { level: "info", message: GENERAL_WARNING },
          { level: "info", message: historicalWarning(0, 0) },
          { level: "caution", message: ACC_DIVERGENCE_WARNING },
          { level: "caution", message: INDEPENDENT_INDICATIONS_WARNING },
        ],
      },
    },
  },
  {
    id: "chads-va-female-sex-only",
    label: "Sexo feminino altera apenas VASc histórico",
    description: "Mulher sem fatores pontuantes: CHA2DS2-VA 0 e CHA2DS2-VASc histórico 1.",
    input: {
      congestiveHeartFailure: false,
      hypertension: false,
      ageGroup: "<65",
      diabetes: false,
      vascularDisease: false,
      strokeTia: false,
      sex: "female",
    },
    expected: {
      cha2ds2VaScore: 0,
      score: 1,
      riskLevel: "low",
      recommendationLevel: "none",
      strokeRisk: 0.6,
      thromboembolismRisk: 0.9,
      breakdown: {
        congestiveHeartFailure: 0,
        hypertension: 0,
        age75plus: 0,
        age65to74: 0,
        diabetes: 0,
        vascularDisease: 0,
        strokeTia: 0,
        female: 1,
      },
      activeFactorKeys: ["female"],
      cha2ds2VaActiveFactorKeys: [],
      treatmentThreshold: "va-0",
      femaleSexOnly: true,
      interpretation: {
        severity: "low",
        summary: "CHA₂DS₂-VA 0: baixo risco tromboembólico",
        recommendationLevel: "none",
        recommendations: [NO_ANTITHROMBOTIC_RECOMMENDATION],
        warnings: [
          { level: "info", message: GENERAL_WARNING },
          { level: "info", message: historicalWarning(1, 0) },
          { level: "caution", message: ACC_DIVERGENCE_WARNING },
          { level: "caution", message: INDEPENDENT_INDICATIONS_WARNING },
          { level: "info", message: FEMALE_WARNING },
        ],
      },
    },
  },
  {
    id: "chads-va-score-1",
    label: "CHA2DS2-VA 1",
    description: "Hipertensão isolada; considerar anticoagulação de forma individualizada.",
    input: {
      congestiveHeartFailure: false,
      hypertension: true,
      ageGroup: "<65",
      diabetes: false,
      vascularDisease: false,
      strokeTia: false,
      sex: "male",
    },
    expected: {
      cha2ds2VaScore: 1,
      score: 1,
      riskLevel: "moderate",
      recommendationLevel: "consider",
      strokeRisk: 0.6,
      thromboembolismRisk: 0.9,
      breakdown: {
        congestiveHeartFailure: 0,
        hypertension: 1,
        age75plus: 0,
        age65to74: 0,
        diabetes: 0,
        vascularDisease: 0,
        strokeTia: 0,
        female: 0,
      },
      activeFactorKeys: ["hypertension"],
      cha2ds2VaActiveFactorKeys: ["hypertension"],
      treatmentThreshold: "va-1",
      femaleSexOnly: false,
      interpretation: {
        severity: "moderate",
        summary: "CHA₂DS₂-VA 1: anticoagulação pode ser considerada de forma individualizada",
        recommendationLevel: "consider",
        recommendations: [CONSIDER_OAC_RECOMMENDATION],
        warnings: [
          { level: "info", message: GENERAL_WARNING },
          { level: "info", message: historicalWarning(1, 1) },
          { level: "caution", message: ACC_DIVERGENCE_WARNING },
          { level: "caution", message: INDEPENDENT_INDICATIONS_WARNING },
        ],
      },
    },
  },
  {
    id: "chads-va-score-2",
    label: "CHA2DS2-VA 2",
    description: "Idade maior ou igual a 75 anos; anticoagulação oral recomendada quando elegível.",
    input: {
      congestiveHeartFailure: false,
      hypertension: false,
      ageGroup: "≥75",
      diabetes: false,
      vascularDisease: false,
      strokeTia: false,
      sex: "male",
    },
    expected: {
      cha2ds2VaScore: 2,
      score: 2,
      riskLevel: "high",
      recommendationLevel: "recommend",
      strokeRisk: 2.2,
      thromboembolismRisk: 2.9,
      breakdown: {
        congestiveHeartFailure: 0,
        hypertension: 0,
        age75plus: 2,
        age65to74: 0,
        diabetes: 0,
        vascularDisease: 0,
        strokeTia: 0,
        female: 0,
      },
      activeFactorKeys: ["age75plus"],
      cha2ds2VaActiveFactorKeys: ["age75plus"],
      treatmentThreshold: "va-2+",
      femaleSexOnly: false,
      interpretation: {
        severity: "high",
        summary: "CHA₂DS₂-VA 2: anticoagulação oral recomendada",
        recommendationLevel: "recommend",
        recommendations: [RECOMMEND_OAC_RECOMMENDATION],
        warnings: [
          { level: "caution", message: GENERAL_WARNING },
          { level: "info", message: historicalWarning(2, 2) },
          { level: "caution", message: ACC_DIVERGENCE_WARNING },
          { level: "caution", message: INDEPENDENT_INDICATIONS_WARNING },
        ],
      },
    },
  },
  {
    id: "chads-va-high-risk-female",
    label: "CHA2DS2-VA alto com VASc histórico distinto",
    description: "Mulher com múltiplos fatores; sexo altera apenas o CHA2DS2-VASc histórico.",
    input: {
      congestiveHeartFailure: false,
      hypertension: true,
      ageGroup: "≥75",
      diabetes: false,
      vascularDisease: false,
      strokeTia: true,
      sex: "female",
    },
    expected: {
      cha2ds2VaScore: 5,
      score: 6,
      riskLevel: "high",
      recommendationLevel: "recommend",
      strokeRisk: 9.7,
      thromboembolismRisk: 13.6,
      breakdown: {
        congestiveHeartFailure: 0,
        hypertension: 1,
        age75plus: 2,
        age65to74: 0,
        diabetes: 0,
        vascularDisease: 0,
        strokeTia: 2,
        female: 1,
      },
      activeFactorKeys: ["hypertension", "age75plus", "strokeTia", "female"],
      cha2ds2VaActiveFactorKeys: ["hypertension", "age75plus", "strokeTia"],
      treatmentThreshold: "va-2+",
      femaleSexOnly: false,
      interpretation: {
        severity: "high",
        summary: "CHA₂DS₂-VA 5: anticoagulação oral recomendada",
        recommendationLevel: "recommend",
        recommendations: [RECOMMEND_OAC_RECOMMENDATION],
        warnings: [
          { level: "caution", message: GENERAL_WARNING },
          { level: "info", message: historicalWarning(6, 5) },
          { level: "caution", message: ACC_DIVERGENCE_WARNING },
          { level: "caution", message: INDEPENDENT_INDICATIONS_WARNING },
          { level: "info", message: FEMALE_WARNING },
        ],
      },
    },
  },
];
