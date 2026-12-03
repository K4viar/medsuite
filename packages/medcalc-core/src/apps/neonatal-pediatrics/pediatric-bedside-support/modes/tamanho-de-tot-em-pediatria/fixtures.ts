import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { PediatricEtTubeInput, PediatricEtTubeResult } from "./schema";

export const fixtures: ClinicalFixture<PediatricEtTubeInput, PediatricEtTubeResult>[] = [
  {
    id: "four-year-old",
    label: "Criança de 4 anos",
    input: { ageYears: 4 },
    expected: {
      title: "Estimativa inicial do TOT",
      value: 4.5,
      unit: "mm DI, com cuff",
      tone: "info",
      uncuffedInternalDiameterMm: 5,
      cuffedInternalDiameterMm: 4.5,
      oralDepthCm: 14,
      uncuffedCalculatedDiameterMm: 5,
      cuffedCalculatedDiameterMm: 4.5,
      metrics: [
        { label: "TOT com cuff", value: 4.5, unit: "mm DI" },
        { label: "TOT sem cuff", value: 5, unit: "mm DI" },
        { label: "Profundidade oral inicial", value: 14, unit: "cm nos dentes/gengiva" },
      ],
      breakdown: [
        { label: "Sem cuff (Cole)", value: "(idade / 4) + 4 = 5 mm" },
        { label: "Com cuff (ANZCOR)", value: "(idade / 4) + 3,5 = 4.5 mm" },
        { label: "Profundidade oral", value: "(idade / 2) + 12 = 14 cm" },
      ],
      interpretation: {
        severity: "none",
        summary: "Para 4 anos, a estimativa inicial é TOT com cuff de 4.5 mm de diâmetro interno.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Profundidade oral inicial estimada em 14 cm nos dentes/gengiva; confirme imediatamente e de forma seriada por capnografia, expansão torácica, ausculta e imagem quando indicada.",
          "A AHA 2025 considera razoável preferir tubo com cuff; selecione o tamanho correto e monitore a pressão, habitualmente abaixo de 20–25 cmH₂O.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "A referência brasileira SBP 2021 usa faixas de peso/comprimento no lábio. Cruze a estimativa por idade com peso ou fita de comprimento e não trate esses pontos de medição como intercambiáveis.",
          },
          {
            level: "caution",
            message:
              "Fórmulas por idade não avaliam anatomia nem diferenças de diâmetro externo entre fabricantes. Deixe tubos 0,5 mm menor e maior disponíveis e troque se houver resistência ou vedação inadequada.",
          },
          {
            level: "caution",
            message:
              "Este modo é limitado a 2–12 anos. Aos 2 anos, o tamanho com cuff vem da faixa etária de 1–2 anos; a fórmula (idade/4) + 3,5 aplica-se somente acima de 2 anos.",
          },
        ],
      },
    },
  },
];
