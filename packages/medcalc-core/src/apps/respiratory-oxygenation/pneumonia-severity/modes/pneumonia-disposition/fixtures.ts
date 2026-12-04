import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PneumoniaDispositionInput, PneumoniaDispositionResult } from "./schema";

export const fixtures: ClinicalFixture<PneumoniaDispositionInput, PneumoniaDispositionResult>[] = [
  {
    id: "young-class-i",
    label: "PSI class I",
    input: {
      ageYears: 40,
      sex: "male",
      nursingHomeResident: false,
      neoplasticDisease: false,
      liverDisease: false,
      congestiveHeartFailure: false,
      cerebrovascularDisease: false,
      renalDisease: false,
      alteredMentalStatus: false,
      respiratoryRate: 18,
      systolicBloodPressure: 120,
      temperatureC: 37,
      pulse: 80,
      arterialPh: 7.4,
      bun: { value: 14, unit: "bun-mg-dl" },
      sodium: 138,
      glucose: 100,
      hematocrit: 40,
      oxygenation: { value: 96, unit: "spo2-percent" },
      pleuralEffusion: false,
    },
    expected: {
      score: 40,
      riskClass: "I",
      disposition: "outpatient",
      classIByRule: true,
      admissionOverrideReasons: [],
      components: {
        demographics: 40,
        nursingHome: 0,
        neoplasticDisease: 0,
        liverDisease: 0,
        congestiveHeartFailure: 0,
        cerebrovascularDisease: 0,
        renalDisease: 0,
        alteredMentalStatus: 0,
        respiratoryRate: 0,
        systolicBloodPressure: 0,
        temperature: 0,
        pulse: 0,
        arterialPh: 0,
        bun: 0,
        sodium: 0,
        glucose: 0,
        hematocrit: 0,
        oxygenation: 0,
        pleuralEffusion: 0,
      },
      bunMgDl: 14,
      interpretation: {
        severity: "low",
        summary: "PSI/PORT classe I, 40 ponto(s).",
        recommendationLevel: "none",
        recommendations: [
          "Classes I-II podem apoiar tratamento ambulatorial quando julgamento clínico, estabilidade, via oral e contexto domiciliar também forem favoráveis.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O PSI e o pathway IDSA usam SpO₂ <90% para hipoxemia. Com medida de SpO₂, a disposição segue o limiar de internação da SBPT (<92%). Os pontos do PSI seguem seu próprio limiar.",
          },
          {
            level: "caution",
            message:
              "Use em adultos imunocompetentes com pneumonia adquirida na comunidade confirmada. O PSI estima mortalidade em 30 dias e não substitui avaliação de sepse, critérios de PAC grave, descompensação, via oral, funcionalidade ou suporte domiciliar.",
          },
        ],
      },
    },
  },
];
