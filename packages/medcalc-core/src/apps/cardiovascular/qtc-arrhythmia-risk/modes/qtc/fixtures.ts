import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { QtcInput, QtcResult } from "./schema";

export const fixtures: ClinicalFixture<QtcInput, QtcResult>[] = [
  {
    id: "adult-reference-range-rr-one-second",
    label: "QT 400 at HR 60",
    input: {
      ageYears: 50,
      qtMs: 400,
      qrsDurationMs: 90,
      rhythmContext: "regular-unpaced",
      sex: "male",
      heartRate: 60,
    },
    expected: {
      rrSeconds: 1,
      heartRate: 60,
      formulas: { bazett: 400, fridericia: 400, framingham: 400, hodges: 400 },
      primaryFormula: "bazett",
      correctionStrategy: "bazett-standard-rate",
      primaryQtc: 400,
      primaryQtcBeforeDisplayRounding: 400,
      brazilianUpperLimitMs: 450,
      ahaUpperLimitMs: 470,
      category: "at-or-below-brazilian-upper-limit",
      interpretation: {
        severity: "low",
        summary: "QTc por Bazett 400 ms: no ou abaixo do limite superior adotado pela SBC.",
        recommendationLevel: "none",
        recommendations: [
          "Resultado no ou abaixo do limite superior da SBC (450 ms), sem excluir risco clínico, efeito de fármacos ou síndrome de QT longo.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "A SBC 2022 usa Bazett habitualmente; este resultado principal aplica Bazett porque a frequência está entre 60 e 90 bpm.",
          },
          {
            level: "caution",
            message:
              "Divergência material: a SBC 2022 aceita até 450 ms em homens e 470 ms em mulheres; a AHA/ACCF usa o percentil 99 de 470/480 ms. A categoria principal segue a SBC; o limite AHA/ACCF deste paciente é 470 ms.",
          },
          {
            level: "caution",
            message:
              "Confirme a medida manual quando a decisão for crítica. Um QTc isolado não diagnostica síndrome de QT longo nem torsades, e avaliações seriadas devem manter derivação, método e fórmula.",
          },
        ],
      },
    },
  },
];
