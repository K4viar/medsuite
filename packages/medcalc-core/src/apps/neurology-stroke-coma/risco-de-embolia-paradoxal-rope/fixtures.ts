import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { RopeInput, RopeResult } from "./schema";

export const fixtures: ClinicalFixture<RopeInput, RopeResult>[] = [
  {
    id: "high-rope-probable",
    label: "RoPE alto com PFO de alto risco",
    input: {
      ageBand: "30-39",
      noHypertension: true,
      noDiabetes: true,
      noPriorStrokeOrTia: true,
      nonsmoker: true,
      corticalInfarct: true,
      highRiskPfoFeature: true,
    },
    expected: {
      title: "RoPE",
      value: 9,
      unit: "pontos",
      tone: "warning",
      score: 9,
      pascalClass: "probable",
      riskEstimate: {
        scoreBand: "9-10",
        pfoAttributableFractionPercent: 88,
        pfoAttributableFractionCiPercent: { lower: 83, upper: 91 },
        twoYearStrokeTiaRecurrencePercent: 2,
        twoYearStrokeTiaRecurrenceCiPercent: { lower: 0, upper: 4 },
      },
      metrics: [
        { label: "RoPE alto", value: "sim" },
        { label: "PASCAL", value: "provável" },
        { label: "Fração atribuível ao PFO (coorte RoPE)", value: "88% (IC95% 83–91%)" },
        { label: "Recorrência AVC/AIT em 2 anos (com PFO)", value: "2% (IC95% 0–4%)" },
      ],
      breakdown: [
        { label: "Idade", value: "30-39 anos", points: 4 },
        { label: "Sem hipertensão", value: "sim", points: 1 },
        { label: "Sem diabetes", value: "sim", points: 1 },
        { label: "Sem AVC/AIT prévio", value: "sim", points: 1 },
        { label: "Não fumante", value: "sim", points: 1 },
        { label: "Infarto cortical em imagem", value: "sim", points: 1 },
        { label: "Característica PFO de alto risco", value: "sim" },
      ],
      interpretation: {
        severity: "moderate",
        summary: "RoPE 9; classificação PASCAL provável para AVC relacionado a PFO.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use em AVC criptogênico com PFO conhecido, junto com neurologia/cardiologia, anatomia do PFO e exclusão de mecanismos alternativos.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "RoPE estima causalidade do PFO, não risco absoluto de recorrência nem indicação isolada de fechamento.",
          },
          {
            level: "caution",
            message:
              "Na coorte do RoPE, a fração atribuível pressupõe prevalência de FOP de 25% na população. A recorrência de AVC/AIT foi estimada em 1.324 participantes com FOP. São estimativas populacionais históricas.",
          },
          {
            level: "info",
            message:
              "A diretriz ESO 2024 recomenda discutir fechamento em 18–60 anos com AVC relacionado ao PFO (PASCAL possível/provável) após excluir outras causas. No Brasil, a SBAVC enfatiza investigação etiológica completa e decisão individual; não há um cutoff nacional independente do RoPE.",
          },
        ],
      },
    },
  },
];
