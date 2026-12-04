import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { CapriniInput, CapriniResult } from "./schema";

export const baselineInput: CapriniInput = {
  ageYears: 35,
  bmi: 24,
  indexProcedure: "none",
  pastMajorSurgeryWithinMonth: false,
  swollenLegs: false,
  varicoseVeins: false,
  pregnantOrPostpartum: false,
  estrogenTherapy: false,
  obstetricComplicationHistory: false,
  recentSeriousInfection: false,
  lungDiagnosisCount: 0,
  hivInfection: false,
  recentMi: false,
  recentOrTreatedHeartFailure: false,
  inflammatoryBowelDisease: false,
  mobility: "unrestricted",
  smokingWithinMonth: false,
  insulinDiabetes: false,
  chemotherapy: false,
  bloodTransfusion: false,
  malignancyEpisodeCount: 0,
  immobilizingCast: false,
  centralVenousAccess: false,
  vteEventCount: 0,
  familyHistoryVte: false,
  geneticThrombophiliaCount: 0,
  acquiredThrombophiliaCount: 0,
  recentStroke: false,
  arthroplastyCount: 0,
  hipPelvisLegFracture: false,
  majorTrauma: false,
  acuteSpinalCordInjury: false,
};

export const fixtures: ClinicalFixture<CapriniInput, CapriniResult>[] = [
  {
    id: "high-risk-caprini",
    label: "Paciente cirúrgico de alto risco",
    input: {
      ...baselineInput,
      ageYears: 78,
      bmi: 32,
      indexProcedure: "over45",
      malignancyEpisodeCount: 1,
      vteEventCount: 1,
      geneticThrombophiliaCount: 1,
      hipPelvisLegFracture: true,
    },
    expected: {
      title: "Caprini",
      value: 19,
      unit: "pontos",
      tone: "danger",
      score: 19,
      riskBand: "high",
      metrics: [{ label: "Faixa ACCP em cirurgia geral ou abdominopélvica", value: "alto" }],
      breakdown: [
        { label: "Idade", value: "78 anos", points: 3 },
        { label: "IMC >25 kg/m²", value: "32 kg/m²", points: 1 },
        { label: "IMC >40 kg/m² (adicional)", value: "32 kg/m²", points: 0 },
        { label: "Cirurgia maior >45 min no último mês", value: "não", points: 0 },
        { label: "Edema atual em uma ou ambas as pernas", value: "não", points: 0 },
        { label: "Varizes salientes visíveis", value: "não", points: 0 },
        { label: "Gestação atual ou parto no último mês", value: "não", points: 0 },
        { label: "Contracepção hormonal, reposição ou fármaco elegível", value: "não", points: 0 },
        { label: "Antecedente obstétrico elegível", value: "não", points: 0 },
        {
          label:
            "Infecção grave com internação e antibiótico IV, incluindo pneumonia ou sepse, no último mês",
          value: "não",
          points: 0,
        },
        { label: "IAM no último mês", value: "não", points: 0 },
        {
          label: "Episódio de insuficiência cardíaca no último mês ou tratamento atual",
          value: "não",
          points: 0,
        },
        { label: "Doença inflamatória intestinal", value: "não", points: 0 },
        { label: "Fumo ou vaporização no último mês", value: "não", points: 0 },
        { label: "Diabetes em uso de insulina", value: "não", points: 0 },
        { label: "Quimioterapia", value: "não", points: 0 },
        { label: "Transfusão sanguínea", value: "não", points: 0 },
        { label: "Infecção pelo HIV (Figura 2)", value: "não", points: 0 },
        { label: "Diagnósticos pulmonares distintos", value: 0, points: 0 },
        { label: "Artroplastias de quadril ou joelho", value: 0, points: 0 },
        { label: "Cirurgia atual", value: ">45 min", points: 2 },
        { label: "Duração da mobilidade restrita", value: "sem restrição", points: 0 },
        {
          label: "Imobilização que impede a ação da panturrilha no último mês",
          value: "não",
          points: 0,
        },
        { label: "Acesso venoso central no último mês", value: "não", points: 0 },
        { label: "Câncer atual/prévio (episódios distintos)", value: 1, points: 2 },
        { label: "História familiar de TEV", value: "não", points: 0 },
        { label: "História prévia de TEV/SVT (eventos não simultâneos)", value: 1, points: 3 },
        { label: "Marcadores de trombofilia conhecidos", value: 1, points: 3 },
        { label: "AVC ou ataque isquêmico transitório no último mês", value: "não", points: 0 },
        { label: "Fratura de quadril, pelve ou perna no último mês", value: "sim", points: 5 },
        { label: "Trauma maior no último mês", value: "não", points: 0 },
        { label: "Lesão medular aguda com paralisia no último mês", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "high",
        summary:
          "Caprini 19 pontos. Faixa de risco alto nas recomendações para cirurgia geral e abdominopélvica.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Avalie risco de sangramento, tipo de cirurgia e protocolo institucional antes de escolher a profilaxia. Reavalie o escore se o quadro mudar.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Esta implementação segue o Caprini RAM 2013 (61–74 anos = 2 pontos). Protocolos locais podem adotar outra versão; o protocolo EBSERH HC-UFMG 2022 resume 60–74 anos. Use o formulário institucional validado.",
          },
        ],
      },
    },
  },
];

export const cumulativeCountFixtures = [
  { count: 0, expectedCancerPoints: 0, expectedVtePoints: 0, expectedThrombophiliaPoints: 0 },
  { count: 1, expectedCancerPoints: 2, expectedVtePoints: 3, expectedThrombophiliaPoints: 3 },
  { count: 2, expectedCancerPoints: 4, expectedVtePoints: 6, expectedThrombophiliaPoints: 6 },
] as const;
