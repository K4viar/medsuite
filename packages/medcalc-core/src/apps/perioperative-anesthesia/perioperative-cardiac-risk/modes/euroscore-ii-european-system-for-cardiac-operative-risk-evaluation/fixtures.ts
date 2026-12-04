import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { EuroscoreIiInput, EuroscoreIiResult } from "./schema";

export const fixtures: ClinicalFixture<EuroscoreIiInput, EuroscoreIiResult>[] = [
  {
    id: "elective-continuous-mortality-estimate-cardiac-surgery",
    label: "Cirurgia cardíaca eletiva com probabilidade contínua estimada",
    input: {
      ageYears: 70,
      sex: "male",
      nyhaClass: 2,
      hasCcsClass4Angina: false,
      hasInsulinDiabetes: false,
      hasExtracardiacArteriopathy: false,
      hasChronicPulmonaryDisease: false,
      hasPoorMobility: false,
      hasPreviousCardiacSurgery: false,
      renalFunction: "normal",
      hasActiveEndocarditis: false,
      hasCriticalPreoperativeState: false,
      lvFunction: "good",
      hasRecentMi: false,
      pulmonaryPressure: "normal",
      urgency: "elective",
      procedureWeight: "isolated-cabg",
      hasThoracicAortaSurgery: false,
    },
    expected: {
      title: "EuroSCORE II",
      value: 0.74,
      unit: "%",
      tone: "info",
      mortalityPercent: 0.74,
      linearPredictor: -4.904,
      metrics: [{ label: "Preditor linear", value: -4.904 }],
      breakdown: [
        { label: "Idade transformada", value: 11, points: 0.314 },
        { label: "Sexo feminino", value: "não", points: 0 },
        { label: "NYHA", value: "Classe II", points: 0.107 },
        { label: "CCS classe IV", value: "não", points: 0 },
        { label: "Diabetes em uso de insulina", value: "não", points: 0 },
        { label: "Arteriopatia extracardíaca", value: "não", points: 0 },
        { label: "Doença pulmonar crônica", value: "não", points: 0 },
        { label: "Mobilidade limitada", value: "não", points: 0 },
        { label: "Cirurgia cardíaca prévia", value: "não", points: 0 },
        { label: "Função renal", value: "Normal (>85 mL/min)", points: 0 },
        { label: "Endocardite ativa", value: "não", points: 0 },
        { label: "Estado pré-operatório crítico", value: "não", points: 0 },
        { label: "Função ventricular esquerda", value: "Boa (FEVE >50%)", points: 0 },
        { label: "IAM recente", value: "não", points: 0 },
        { label: "Pressão pulmonar", value: "Sem hipertensão (PASP <31 mmHg)", points: 0 },
        { label: "Urgência", value: "Eletiva", points: 0 },
        { label: "Peso do procedimento", value: "CRM isolada", points: 0 },
        { label: "Cirurgia de aorta torácica", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "none",
        summary: "EuroSCORE II: mortalidade hospitalar estimada 0.74%.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use para estimativa de risco operatório em cirurgia cardíaca aberta adulta junto com avaliação cirúrgica e fatores não capturados pelo modelo.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "O desfecho primário original é mortalidade hospitalar na base hospitalar após cirurgia cardíaca adulta (mortalidade em 30 e 90 dias foi secundária). Use as definições originais das variáveis: a estimativa é para grupos semelhantes, não para o indivíduo; confirme a calibração local, especialmente em populações brasileiras.",
          },
          {
            level: "caution",
            message:
              "Não aplique em cirurgia não cardíaca nem em procedimentos transcateter, como TAVI, que não foram validados no conjunto original.",
          },
        ],
      },
    },
  },
];
