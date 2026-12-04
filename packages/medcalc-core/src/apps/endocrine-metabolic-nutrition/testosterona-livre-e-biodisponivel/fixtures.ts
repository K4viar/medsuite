import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { TestosteroneInput, TestosteroneResult } from "./schema";

export const fixtures: ClinicalFixture<TestosteroneInput, TestosteroneResult>[] = [
  {
    id: "adult-typical-shbg",
    label: "SHBG usual com testosterona total adulta",
    input: { totalTestosteroneNmolL: 18, shbgNmolL: 30, albuminGDl: 4.3 },
    expected: {
      title: "Testosterona livre calculada",
      value: 115.8,
      unit: "pg/mL",
      tone: "info",
      freeTestosteroneNmolL: 0.4014,
      freeTestosteronePgMl: 115.8,
      bioavailableTestosteroneNmolL: 9.407,
      bioavailableTestosteroneNgDl: 271.3,
      freeFractionPercent: 2.23,
      bioavailableFractionPercent: 52.3,
      interpretation: {
        severity: "none",
        summary:
          "Estimativa de testosterona livre e biodisponível pelo modelo de Vermeulen; interprete com o intervalo do laboratório e o quadro clínico.",
        recommendationLevel: "consider",
        recommendations: [
          "Use como estimativa quando testosterona livre por método de referência (preferencialmente diálise de equilíbrio com LC-MS/MS) não estiver disponível.",
          "Para investigação de hipogonadismo masculino, correlacione sintomas, idade, sexo, horário da coleta, SHBG, albumina e método do laboratório; confirme testosterona total baixa em uma segunda coleta matinal antes de condutas.",
          "A fração livre calculada é 2,23% e a biodisponível 52,3%; não use esses percentuais isoladamente para indicar tratamento.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "O cálculo usa testosterona total, SHBG e albumina sérica medidas em equilíbrio de massa (Ka albumina 3,6 × 10⁴ L/mol; Ks SHBG 1,0 × 10⁹ L/mol). Não atribui faixa de normalidade nem diagnóstico.",
          },
          {
            level: "caution",
            message:
              "É uma estimativa, não uma concentração medida. Imunoensaios diretos de testosterona livre são pouco confiáveis; quando houver discordância clínica, gestação ou necessidade decisória, prefira método de referência e orientação especializada.",
          },
          {
            level: "caution",
            message:
              "O estudo original encontrou discrepância na gestação, quando o estradiol ocupa sítios do SHBG. O modelo não foi validado aqui para gestantes, crianças/adolescentes, doença crítica ou alterações importantes de proteínas ligadoras.",
          },
        ],
      },
    },
  },
];
