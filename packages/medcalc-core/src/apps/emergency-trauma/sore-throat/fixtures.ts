import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { SoreThroatInput, SoreThroatResult } from "./schema";

export const fixtures: ClinicalFixture<SoreThroatInput, SoreThroatResult>[] = [
  {
    id: "centor-low",
    label: "Centor",
    input: {
      mode: "centor",
      ageYears: 30,
      historyOfTemperatureGt38: false,
      tonsillarExudate: false,
      tenderAnteriorCervicalNodes: false,
      coughAbsent: false,
    },
    expected: {
      mode: "centor",
      score: 0,
      title: "Centor",
      value: 0,
      unit: "pontos",
      band: "low",
      tone: "success",
      interpretation: {
        severity: "low",
        summary: "Centor: 0 pontos.",
        recommendationLevel: "none",
        recommendations: [
          "NICE NG84: não oferecer antibiótico de rotina; orientar cuidados sintomáticos e reavaliação se houver piora.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Não use estes escores se houver sinais de via aérea ameaçada, abscesso peritonsilar, imunossupressão importante, febre reumática prévia ou toxicidade sistêmica.",
          },
          {
            level: "info",
            message:
              "Aplique o instrumento selecionado pelo caminho NICE NG84, sem combinar seu resultado com outros escores.",
          },
          {
            level: "info",
            message:
              "A orientação NICE é internacional; confirme diagnóstico e conduta no protocolo brasileiro/local aplicável.",
          },
        ],
      },
    },
  },
  {
    id: "mcisaac-low",
    label: "McIsaac",
    input: {
      mode: "mcisaac",
      ageYears: 45,
      reportedOrMeasuredTemperatureGt38: false,
      tonsillarExudateOrSwelling: false,
      tenderAnteriorCervicalNodes: false,
      coughAbsent: false,
    },
    expected: {
      mode: "mcisaac",
      score: -1,
      title: "McIsaac",
      value: -1,
      unit: "pontos",
      band: "low",
      tone: "success",
      interpretation: {
        severity: "low",
        summary: "McIsaac: -1 pontos.",
        recommendationLevel: "none",
        recommendations: [
          "Baixa probabilidade após ajuste por idade; evite antibiótico de rotina.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Não use estes escores se houver sinais de via aérea ameaçada, abscesso peritonsilar, imunossupressão importante, febre reumática prévia ou toxicidade sistêmica.",
          },
          {
            level: "info",
            message:
              "McIsaac estima probabilidade de estreptococo; não equivale ao caminho de prescrição NICE de Centor ou FeverPAIN.",
          },
          {
            level: "info",
            message:
              "A orientação NICE é internacional; confirme diagnóstico e conduta no protocolo brasileiro/local aplicável.",
          },
        ],
      },
      ageAdjustment: -1,
      metrics: [
        {
          label: "Ajuste por idade",
          value: -1,
          unit: "pontos",
        },
      ],
    },
  },
  {
    id: "feverpain-intermediate",
    label: "FeverPAIN",
    input: {
      mode: "feverpain",
      ageYears: 30,
      feverLast24Hours: true,
      purulence: true,
      attendsRapidlyWithin3Days: false,
      severelyInflamedTonsils: false,
      noCoughOrCoryza: false,
    },
    expected: {
      mode: "feverpain",
      score: 2,
      title: "FeverPAIN",
      value: 2,
      unit: "pontos",
      band: "intermediate",
      tone: "warning",
      interpretation: {
        severity: "moderate",
        summary: "FeverPAIN: 2 pontos.",
        recommendationLevel: "consider",
        recommendations: [
          "NICE NG84: considerar cuidados sem antibiótico ou prescrição diferida, conforme avaliação clínica.",
        ],
        warnings: [
          {
            level: "caution",
            message:
              "Não use estes escores se houver sinais de via aérea ameaçada, abscesso peritonsilar, imunossupressão importante, febre reumática prévia ou toxicidade sistêmica.",
          },
          {
            level: "info",
            message:
              "Aplique o instrumento selecionado pelo caminho NICE NG84, sem combinar seu resultado com outros escores.",
          },
          {
            level: "info",
            message:
              "A orientação NICE é internacional; confirme diagnóstico e conduta no protocolo brasileiro/local aplicável.",
          },
        ],
      },
    },
  },
];
