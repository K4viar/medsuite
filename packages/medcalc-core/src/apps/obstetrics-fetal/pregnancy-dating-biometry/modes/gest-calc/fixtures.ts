import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { GestCalcInput, GestCalcResult } from "./schema";

export const fixtures: ClinicalFixture<GestCalcInput, GestCalcResult>[] = [
  {
    id: "gest-calc-dum-dating",
    label: "Datação por DUM",
    description: "Gestação datada por DUM sem discrepância.",
    input: {
      mode: "DUM",
      dumDate: "2026-01-07",
      usgDate: null,
      usgWeeks: 0,
      usgDays: 0,
      manualWeeks: 0,
      manualDays: 0,
      isFirstUltrasound: null,
      referenceDate: "2026-04-01",
    },
    expected: {
      selectedMethod: "DUM",
      gestationalAgeWeeks: 12,
      gestationalAgeDays: 0,
      edd: "2026-10-14",
      trimester: "1º Trimestre",
      datingBasis: "dum",
      discrepancy: null,
      decision: {
        reason: "mode-dum",
        message: "DUM mantida como base porque o modo DUM foi selecionado.",
        requiresClinicalReview: false,
      },
      candidates: {
        dum: {
          gestationalAgeWeeks: 12,
          gestationalAgeDays: 0,
          edd: "2026-10-14",
          method: "DUM",
          trimester: "1º Trimestre",
          referenceDate: "2026-01-07",
        },
        usg: null,
        manual: null,
      },
      interpretation: {
        severity: "low",
        summary: "IG atual: 12 semanas e 0 dias. Datação clínica baseada em DUM.",
        recommendationLevel: "consider",
        recommendations: [
          "DPP estimada em 2026-10-14.",
          "Manter a referência obstétrica atual e seguir o cronograma pré-natal conforme a idade gestacional calculada.",
        ],
        warnings: [],
      },
    },
  },
  {
    id: "gest-calc-usg-redating",
    label: "Redatação por USG",
    description: "USG em janela preferencial com discrepância relevante em relação à DUM.",
    input: {
      mode: "USG",
      dumDate: "2026-01-01",
      usgDate: "2026-03-01",
      usgWeeks: 6,
      usgDays: 0,
      manualWeeks: 0,
      manualDays: 0,
      isFirstUltrasound: true,
      referenceDate: "2026-04-01",
    },
    expected: {
      selectedMethod: "USG",
      gestationalAgeWeeks: 10,
      gestationalAgeDays: 3,
      edd: "2026-10-25",
      trimester: "1º Trimestre",
      datingBasis: "usg",
      discrepancy: {
        hasDiscrepancy: true,
        diffDays: 17,
        threshold: 5,
        message:
          "Erro de Datação: Diferença de 17 dias excede o limite de 5 dias para esta IG (ACOG CO 700).",
      },
      decision: {
        reason: "usg-redating",
        message:
          "USG adotado: diferença de 17 dias excede o limite de 5 dias para esta janela (ACOG CO 700).",
        requiresClinicalReview: false,
      },
      candidates: {
        dum: {
          gestationalAgeWeeks: 12,
          gestationalAgeDays: 6,
          edd: "2026-10-08",
          method: "DUM",
          trimester: "1º Trimestre",
          referenceDate: "2026-01-01",
        },
        usg: {
          gestationalAgeWeeks: 10,
          gestationalAgeDays: 3,
          edd: "2026-10-25",
          method: "USG",
          trimester: "1º Trimestre",
          referenceDate: "2026-03-01",
          referenceGa: { weeks: 6, days: 0 },
        },
        manual: null,
      },
      interpretation: {
        severity: "moderate",
        summary: "IG atual: 10 semanas e 3 dias. Datação clínica baseada em USG.",
        recommendationLevel: "recommend",
        recommendations: [
          "DPP estimada em 2026-10-25.",
          "Revisar e documentar a base de datação obstétrica à luz da decisão clínica indicada.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "USG adotado: diferença de 17 dias excede o limite de 5 dias para esta janela (ACOG CO 700).",
          },
        ],
      },
    },
  },
  {
    id: "gest-calc-third-trimester-first-usg",
    label: "Primeiro USG no terceiro trimestre",
    description:
      "Redatação tardia explicitamente marcada para revisão clínica quando este é o primeiro USG.",
    input: {
      mode: "USG",
      dumDate: "2026-01-01",
      usgDate: "2026-08-07",
      usgWeeks: 28,
      usgDays: 0,
      manualWeeks: 0,
      manualDays: 0,
      isFirstUltrasound: true,
      referenceDate: "2026-08-10",
    },
    expected: {
      selectedMethod: "USG",
      gestationalAgeWeeks: 28,
      gestationalAgeDays: 3,
      edd: "2026-10-30",
      trimester: "3º Trimestre",
      datingBasis: "usg",
      discrepancy: {
        hasDiscrepancy: true,
        diffDays: 22,
        threshold: 21,
        message:
          "Erro de Datação: Diferença de 22 dias excede o limite de 21 dias para esta IG (ACOG CO 700).",
      },
      decision: {
        reason: "third-trimester-usg-redating",
        message:
          "Primeiro USG realizado no 3º trimestre com diferença superior a 21 dias: o USG foi adotado, mas a decisão exige avaliação do quadro clínico completo e vigilância do crescimento fetal.",
        requiresClinicalReview: true,
      },
      candidates: {
        dum: {
          gestationalAgeWeeks: 31,
          gestationalAgeDays: 4,
          edd: "2026-10-08",
          method: "DUM",
          trimester: "3º Trimestre",
          referenceDate: "2026-01-01",
        },
        usg: {
          gestationalAgeWeeks: 28,
          gestationalAgeDays: 3,
          edd: "2026-10-30",
          method: "USG",
          trimester: "3º Trimestre",
          referenceDate: "2026-08-07",
          referenceGa: { weeks: 28, days: 0 },
        },
        manual: null,
      },
      interpretation: {
        severity: "moderate",
        summary: "IG atual: 28 semanas e 3 dias. Datação clínica baseada em USG.",
        recommendationLevel: "recommend",
        recommendations: [
          "DPP estimada em 2026-10-30.",
          "Revisar e documentar a base de datação obstétrica à luz da decisão clínica indicada.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Primeiro USG realizado no 3º trimestre com diferença superior a 21 dias: o USG foi adotado, mas a decisão exige avaliação do quadro clínico completo e vigilância do crescimento fetal.",
          },
        ],
      },
    },
  },
];
