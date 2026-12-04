import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { FisherInput, FisherResult } from "./schema";

export const fixtures: ClinicalFixture<FisherInput, FisherResult>[] = [
  {
    id: "fisher-three",
    label: "Fisher 3",
    input: { grade: "3" },
    expected: {
      title: "Fisher clássico",
      value: 3,
      tone: "danger",
      grade: 3,
      metrics: [{ label: "Grau Fisher", value: "Fisher 3" }],
      interpretation: {
        severity: "high",
        summary:
          "Coágulo localizado ou camada vertical de sangue subaracnoideo com espessura >= 1 mm.",
        recommendationLevel: "urgent",
        recommendations: [
          "Diante de suspeita clínica ou HSA confirmada, mantenha avaliação neurovascular/neurocirúrgica urgente; não use o grau para adiar diagnóstico, monitorização ou tratamento.",
        ],
        warnings: [
          {
            level: "danger",
            message:
              "Fisher clássico descreve o padrão de sangue na TC e estima risco histórico de vasoespasmo; não é diagnóstico, prognóstico individual nem decisão terapêutica isolada.",
          },
          {
            level: "info",
            message:
              "Este resultado descreve o Fisher clássico, não a escala Fisher modificada. Na escala clássica, HSA espessa/coágulo cisternal permanece grau 3 mesmo com sangue intraventricular.",
          },
        ],
      },
    },
  },
];
