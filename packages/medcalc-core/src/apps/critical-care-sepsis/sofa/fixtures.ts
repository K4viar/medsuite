import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { SofaInput, SofaResult } from "./schema";

export const fixtures: ClinicalFixture<SofaInput, SofaResult>[] = [
  {
    id: "sofa-complete-multisystem",
    label: "Complete assessment",
    description: "Paciente com disfunção orgânica multissistêmica.",
    input: {
      mode: "sofa",
      respiratory: { pao2: 90, fio2: 0.3 },
      coagulation: { platelets: 85 },
      hepatic: { bilirubin: 2.4 },
      cardiovascular: {
        map: 65,
        vasoactiveStatus: "none",
        dopamine: { inUse: false, dose: undefined },
        dobutamine: { inUse: false },
        epinephrine: { inUse: false, dose: undefined },
        norepinephrine: { inUse: false, dose: undefined },
      },
      neurologic: { glasgow: 12 },
      renal: { creatinine: 2.2, urineOutput: 850 },
    },
    expected: {
      mode: "sofa",
      totalScore: 10,
      evaluatedSystems: 6,
      isComplete: true,
      systems: {
        respiratory: {
          status: "scored",
          score: 1,
          fio2Fraction: 0.3,
          pao2Fio2Ratio: 300,
          supportConsidered: null,
        },
        coagulation: { status: "scored", score: 2 },
        hepatic: { status: "scored", score: 2 },
        cardiovascular: {
          status: "scored",
          score: 1,
          appliedRule: "PAM < 70 mmHg",
          matchedCriteria: ["PAM < 70 mmHg"],
        },
        neurologic: { status: "scored", score: 2 },
        renal: {
          status: "scored",
          score: 2,
          creatinineScore: 2,
          urineOutputScore: 0,
          appliedRule: "Creatinina 2,0–3,4 mg/dL",
        },
      },
      interpretation: {
        severity: "none",
        summary: "SOFA-1 total 10/24 com os seis sistemas avaliados.",
        recommendationLevel: "none",
        recommendations: [
          "O SOFA clássico (SOFA-1) quantifica a carga de disfunção orgânica e deve ser interpretado no contexto clínico global, sem substituir avaliação médica.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Não imputar dados ausentes como normais; sistemas incompletos permanecem como não avaliados.",
          },
          {
            level: "info",
            message:
              "O escore não fornece recomendações terapêuticas automáticas e não deve ser usado isoladamente para decisões de conduta.",
          },
          {
            level: "info",
            message:
              "Na componente cardiovascular, os limiares de dose devem refletir uso por infusão vasoativa contínua por pelo menos 1 hora.",
          },
          {
            level: "info",
            message:
              "Este app não aplica ajuste automático para terapia renal substitutiva; quando houver TRS, use estratégia institucional explícita para o componente renal.",
          },
          {
            level: "info",
            message:
              "Este modo implementa o SOFA clássico (SOFA-1). O SOFA-2 foi publicado em 2025, altera os seis domínios e não é calculado por este módulo; as duas versões não devem ser misturadas.",
          },
        ],
      },
    },
  },
  {
    id: "sofa-partial",
    label: "Partial assessment",
    description: "Avaliação parcial com domínios incompletos.",
    input: {
      mode: "sofa",
      respiratory: { pao2: 80, fio2: 0.5, respiratorySupport: true },
      coagulation: { platelets: undefined },
      hepatic: { bilirubin: undefined },
      cardiovascular: {
        map: undefined,
        vasoactiveStatus: undefined,
        dopamine: { inUse: false, dose: undefined },
        dobutamine: { inUse: false },
        epinephrine: { inUse: false, dose: undefined },
        norepinephrine: { inUse: false, dose: undefined },
      },
      neurologic: { glasgow: 14 },
      renal: { creatinine: undefined, urineOutput: 450 },
    },
    expected: {
      mode: "sofa",
      totalScore: null,
      evaluatedSystems: 3,
      isComplete: false,
      systems: {
        respiratory: {
          status: "scored",
          score: 3,
          fio2Fraction: 0.5,
          pao2Fio2Ratio: 160,
          supportConsidered: true,
        },
        coagulation: { status: "not-evaluated", score: null },
        hepatic: { status: "not-evaluated", score: null },
        cardiovascular: {
          status: "not-evaluated",
          score: null,
          appliedRule: null,
          matchedCriteria: [],
        },
        neurologic: { status: "scored", score: 1 },
        renal: {
          status: "scored",
          score: 3,
          creatinineScore: null,
          urineOutputScore: 3,
          appliedRule: "Diurese < 500 mL/dia",
        },
      },
      interpretation: null,
    },
  },
  {
    id: "qsofa-positive",
    label: "qSOFA positive",
    description: "Estratificação complementar com dois critérios positivos.",
    input: {
      mode: "qsofa",
      alteredMentalStatus: true,
      respiratoryRateGte22: false,
      systolicBloodPressureLte100: true,
      glasgow: 14,
      respiratoryRate: 20,
      systolicBloodPressure: 96,
    },
    expected: {
      mode: "qsofa",
      score: 2,
      highRisk: true,
      positiveCriteria: 2,
      criteria: {
        alteredMentalStatus: true,
        respiratoryRateGte22: false,
        systolicBloodPressureLte100: true,
      },
      interpretation: {
        severity: "high",
        summary:
          "qSOFA positivo (2/3). Risco elevado e necessidade de interpretação clínica contextual.",
        recommendationLevel: "none",
        recommendations: [
          "Use o qSOFA apenas como estratificação complementar de risco; ele não deve ser a ferramenta única preferencial para rastrear sepse.",
        ],
        warnings: [
          {
            level: "info",
            message: "O qSOFA não confirma sepse nem define tratamento por si só.",
          },
          {
            level: "info",
            message:
              "A interpretação deve considerar contexto clínico, tendência evolutiva e reavaliações seriadas quando indicadas.",
          },
          {
            level: "info",
            message:
              "Um resultado qSOFA >= 2 sugere maior risco, mas não confirma sepse e não substitui a avaliação formal de disfunção orgânica pelo SOFA-1 completo quando aplicável.",
          },
          {
            level: "info",
            message:
              "A Surviving Sepsis Campaign 2026 recomenda NEWS/NEWS2, MEWS ou SIRS em vez de qSOFA quando uma única ferramenta hospitalar de rastreio é usada.",
          },
          {
            level: "info",
            message:
              "No Brasil, o protocolo oficial do ILAS também orienta não usar qSOFA para triagem de suspeita de sepse por sua baixa sensibilidade; seu papel é complementar a estratificação de risco após uma triagem mais sensível.",
          },
        ],
      },
    },
  },
];
