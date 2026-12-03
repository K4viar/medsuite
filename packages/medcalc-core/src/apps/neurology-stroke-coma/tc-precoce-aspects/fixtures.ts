import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { AspectsInput, AspectsResult } from "./schema";

export const normalAspectsInput: AspectsInput = {
  hasCaudateChange: false,
  hasLentiformChange: false,
  hasInternalCapsuleChange: false,
  hasInsulaChange: false,
  hasM1Change: false,
  hasM2Change: false,
  hasM3Change: false,
  hasM4Change: false,
  hasM5Change: false,
  hasM6Change: false,
};

export const fixtures: ClinicalFixture<AspectsInput, AspectsResult>[] = [
  {
    id: "aspects-seven",
    label: "Três regiões acometidas",
    input: { ...normalAspectsInput, hasInsulaChange: true, hasM1Change: true, hasM2Change: true },
    expected: {
      title: "ASPECTS",
      value: 7,
      unit: "pontos",
      tone: "warning",
      score: 7,
      affectedRegions: 3,
      extentBand: "intermediate",
      metrics: [{ label: "Regiões com alteração precoce", value: 3, unit: "/10" }],
      breakdown: [
        { label: "Caudado", value: "não", points: 0 },
        { label: "Núcleo lentiforme", value: "não", points: 0 },
        { label: "Cápsula interna", value: "não", points: 0 },
        { label: "Ínsula", value: "sim", points: -1 },
        { label: "M1", value: "sim", points: -1 },
        { label: "M2", value: "sim", points: -1 },
        { label: "M3", value: "não", points: 0 },
        { label: "M4", value: "não", points: 0 },
        { label: "M5", value: "não", points: 0 },
        { label: "M6", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "moderate",
        summary: "ASPECTS 7/10: alterações intermediárias no território da ACM.",
        recommendationLevel: "consider",
        recommendations: [
          "Use junto com tempo de início, NIHSS, oclusão vascular, perfusão, contraindicações e protocolo local de reperfusão.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "ASPECTS clássico depende de TC sem contraste de boa qualidade e da interpretação do hemisfério sintomático por avaliador treinado; não se aplica diretamente à circulação posterior (pc-ASPECTS), CTA ou perfusão.",
          },
          {
            level: "info",
            message:
              "O escore é descritivo e não define trombólise ou trombectomia isoladamente. O PCDT brasileiro usa ASPECTS <6 como exclusão para trombectomia até 8 horas, enquanto a diretriz AHA/ASA 2026 ampliou a elegibilidade de pacientes selecionados com ASPECTS 3–5; siga o protocolo vigente do serviço.",
          },
        ],
      },
    },
  },
];
