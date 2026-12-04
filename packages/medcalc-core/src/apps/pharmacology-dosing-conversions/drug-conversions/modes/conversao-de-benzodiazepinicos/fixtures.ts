import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { BenzodiazepineConversionInput, BenzodiazepineConversionResult } from "./schema";

export const fixtures: ClinicalFixture<
  BenzodiazepineConversionInput,
  BenzodiazepineConversionResult
>[] = [
  {
    id: "lorazepam-to-diazepam",
    label: "Lorazepam 0,5 mg para diazepam",
    input: { fromBenzodiazepine: "lorazepam", toBenzodiazepine: "diazepam", doseMg: 0.5 },
    expected: {
      title: "Equivalente aproximado",
      value: "5",
      unit: "mg",
      tone: "warning",
      diazepamEquivalentMg: 5,
      convertedDoseMg: 5,
      metrics: [
        { label: "Origem", value: "0.5 mg de Lorazepam" },
        { label: "Equivalente em diazepam", value: "5", unit: "mg" },
        { label: "Destino", value: "Diazepam" },
      ],
      interpretation: {
        severity: "low",
        summary: "0.5 mg de Lorazepam ≈ 5 mg de Diazepam.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use somente como apoio educativo para revisão/troca gradual; confirme via, formulação e intervalo e ajuste por idade, fragilidade, função hepática, tolerância cruzada e indicação.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Equivalências de benzodiazepínicos são aproximadas, variam entre fontes e representam doses orais; não são dose automática nem prescrição para sedação, abstinência aguda, epilepsia/status ou intoxicação.",
          },
          {
            level: "caution",
            message:
              "Tolerância cruzada e resposta clínica podem não coincidir; não aplique sem avaliação especializada a crianças, gestação/lactação, idosos frágeis ou doença hepática/renal relevante.",
          },
          {
            level: "caution",
            message:
              "Divergência entre fontes: a ASAM 2025 publica mais de uma tabela de equivalência, e o protocolo brasileiro do INC usa equivalências pediátricas e específicas de sedação/rota. Esta calculadora segue a tabela oral escocesa, complementada pelo valor Ashton/ASAM para alprazolam, sem misturar os caminhos.",
          },
        ],
      },
    },
  },
];
