import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { RodwellSepsisInput, RodwellSepsisResult } from "./schema";

export const lowRiskInput: RodwellSepsisInput = {
  hasAbnormalTotalLeukocyteCount: true,
  totalNeutrophilCount: "normal",
  hasElevatedImmatureNeutrophilCount: false,
  hasElevatedImmatureToTotalRatio: true,
  hasImmatureToMatureRatioAtLeastPoint3: false,
  hasPlateletsAtMost150000: false,
  hasDegenerativeNeutrophilChanges: false,
};

export const fixtures: ClinicalFixture<RodwellSepsisInput, RodwellSepsisResult>[] = [
  {
    id: "low-score",
    label: "Rodwell menor que 3",
    input: lowRiskInput,
    expected: {
      title: "Escore de Rodwell",
      value: 2,
      unit: "pontos",
      tone: "success",
      score: 2,
      band: "low",
      breakdown: [
        { label: "Leucócitos totais anormais", value: "Presente", points: 1 },
        {
          label: "Contagem total de neutrófilos (PMN)",
          value: "Normal para idade/peso",
          points: 0,
        },
        { label: "Neutrófilos imaturos elevados", value: "Ausente", points: 0 },
        { label: "Relação imaturos/totais (I:T) elevada", value: "Presente", points: 1 },
        { label: "Relação imaturos/maduros (I:M) ≥0,30", value: "Ausente", points: 0 },
        { label: "Plaquetas ≤150.000/mm³", value: "Ausente", points: 0 },
        {
          label: "Alterações degenerativas pronunciadas em neutrófilos",
          value: "Ausente",
          points: 0,
        },
      ],
      interpretation: {
        severity: "low",
        summary:
          "Rodwell 2/8: 0–2 pontos: sepse menos provável pelo hemograma; não confirma nem exclui sepse.",
        recommendationLevel: "none",
        recommendations: [
          "Se a suspeita clínica persistir, mantenha avaliação clínica seriada e siga o protocolo neonatal para hemocultura e exames complementares.",
        ],
        warnings: [
          {
            level: "danger",
            message:
              "O escore é uma triagem hematológica auxiliar, não um diagnóstico nem um gatilho terapêutico. Hemocultura, avaliação clínica e reavaliação seriada continuam essenciais.",
          },
          {
            level: "caution",
            message:
              "Contagens de leucócitos/neutrófilos e a relação I:T dependem de idade gestacional, peso ao nascer e hora de vida; use referências neonatais locais e unidades em células/mm³.",
          },
          {
            level: "info",
            message:
              "Diretrizes atuais ressaltam a baixa especificidade dos índices leucocitários isolados; um resultado baixo não exclui sepse e um alto não a confirma.",
          },
        ],
      },
    },
  },
];
