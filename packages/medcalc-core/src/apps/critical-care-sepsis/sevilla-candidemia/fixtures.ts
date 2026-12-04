import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { SevilleInput, SevilleResult } from "./schema";

export const highRiskSevilleInput: SevilleInput = {
  candidaColonization: "three-or-more-sites",
  hasCandiduriaGreaterThan10kCfuMl: true,
  icuStay: "more-than-15-days",
  hasBroadSpectrumAntibioticsLongerThan7Days: true,
  hasApacheIiGreaterThan15AtIcuAdmission: true,
  hasMajorAbdominalSurgeryOrPancreatitis: true,
  hasHemodialysisOrContinuousHemodiafiltration: true,
  hasPrednisoneEquivalentGreaterThan500MgPast15Days: true,
  hasAtLeastTwoInvasiveDevices: true,
  hasParenteralNutrition: true,
  clinicalStatus: "septic-shock",
  hasImprovementAfterVascularAccessRemoval: false,
};

export const fixtures: ClinicalFixture<SevilleInput, SevilleResult>[] = [
  {
    id: "high-risk-seville",
    label: "Paciente de UTI com alto risco de Candida invasiva",
    input: highRiskSevilleInput,
    expected: {
      title: "Escore de Sevilla",
      value: 18,
      unit: "pontos",
      tone: "neutral",
      score: 18,
      riskBand: "high",
      metrics: [{ label: "Faixa histórica de alto risco", value: ">12" }],
      breakdown: [
        { label: "Colonização por Candida", value: "3 ou mais sítios", points: 3 },
        { label: "Candidúria >10⁴ UFC/mL", value: "sim", points: 1 },
        { label: "Tempo de UTI", value: ">15 dias", points: 1 },
        { label: "Antibiótico amplo espectro por >7 dias", value: "sim", points: 1 },
        { label: "APACHE II na admissão à UTI >15", value: "sim", points: 1 },
        { label: "Cirurgia abdominal maior ou pancreatite", value: "sim", points: 1 },
        { label: "Hemodiálise ou hemodiafiltração contínua", value: "sim", points: 1 },
        { label: "Prednisona-equivalente >500 mg nos 15 dias prévios", value: "sim", points: 1 },
        { label: "Pelo menos 2 dispositivos invasivos", value: "sim", points: 1 },
        { label: "Nutrição parenteral", value: "sim", points: 1 },
        { label: "Estado clínico atual", value: "choque séptico", points: 6 },
        { label: "Melhora após retirada de acesso vascular", value: "não", points: 0 },
      ],
      interpretation: {
        severity: "none",
        summary:
          "Escore de Sevilla 18: classificação histórica de risco alto para candidíase invasiva.",
        recommendationLevel: "consider",
        recommendations: [
          "Não inicie nem omita antifúngico com base no Sevilla. Integre avaliação clínica, culturas de sangue e sítios estéreis, biomarcadores quando disponíveis, epidemiologia local e stewardship.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Escopo histórico: paciente crítico adulto, não neutropênico, em UTI. O escore foi construído por consenso, não foi validado prospectivamente e seus pontos de corte são orientativos.",
          },
          {
            level: "caution",
            message:
              "Diretrizes vigentes divergem: o padrão latino-americano publicado pela SBI em 2025 cita CCI, Candida score e EORTC/MSG, não Sevilla, e desencoraja terapia empírica rotineira em baixo risco; a ATS sugere contra profilaxia ou terapia empírica rotineira em críticos não neutropênicos sem transplante.",
          },
          {
            level: "info",
            message:
              "“Sepse grave” conserva a definição histórica Sepsis-2 do instrumento: sepse associada a disfunção orgânica, hipoperfusão ou hipotensão.",
          },
        ],
      },
    },
  },
];
