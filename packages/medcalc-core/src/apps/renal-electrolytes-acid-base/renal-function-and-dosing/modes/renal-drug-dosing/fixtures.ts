import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { RenalDrugDosingInput, RenalDrugDosingResult } from "./schema";

export const fixtures: ClinicalFixture<RenalDrugDosingInput, RenalDrugDosingResult>[] = [
  {
    id: "male-prescribing-support",
    label: "Male renal dosing support",
    input: {
      ageYears: 60,
      sex: "male",
      heightCm: 177.8,
      weightKg: 90,
      serumCreatinineMgDl: 1.2,
      indexedEgfr: 60,
      isPregnant: false,
      hasUnstableCreatinine: false,
      isReceivingKidneyReplacementTherapy: false,
    },
    expected: {
      idealBodyWeightKg: 73,
      adjustedBodyWeightKg: 79.8,
      bodyMassIndex: 28.5,
      bodySurfaceAreaM2: 2.1,
      cockcroftGault: { actualBodyWeight: 83.3, idealBodyWeight: 67.6, adjustedBodyWeight: 73.9 },
      nonIndexedEgfr: 72.1,
      interpretation: {
        severity: "none",
        summary:
          "Compare o método exigido pelo medicamento. IMC 28.5 kg/m²; superfície corporal 2.1 m².",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Prefira uma equação de eTFG atual quando a bula ou o protocolo aceitá-la; use Cockcroft–Gault apenas quando a fonte de dose o exigir.",
          "Para uma bula baseada em Cockcroft–Gault, confirme também qual definição de peso ela ou o protocolo institucional especifica.",
          "AdjBW0,4 é exibido como comparação em sobrepeso/obesidade, não como escolha automática para qualquer medicamento.",
          "eTFG não indexada estimada para dose: 72.1 mL/min.",
          "Perto de um corte de dose ou com índice terapêutico estreito, considere eTFG creatinina-cistatina C ou TFG medida.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Cockcroft–Gault foi derivada com creatinina não padronizada e apresenta variação importante conforme o peso empregado; os três resultados não são alternativas equivalentes.",
          },
          {
            level: "caution",
            message:
              "Divergência de fontes: rótulos antigos ainda podem exigir Cockcroft–Gault, enquanto KDIGO 2024, FDA 2024, NIDDK e NKF favorecem equações contemporâneas de eTFG para a maioria das decisões.",
          },
          {
            level: "info",
            message:
              "Este painel não faz estadiamento de DRC; extremos corporais, amputação, edema, baixa massa muscular e dieta podem exigir método confirmatório.",
          },
        ],
      },
    },
  },
];
