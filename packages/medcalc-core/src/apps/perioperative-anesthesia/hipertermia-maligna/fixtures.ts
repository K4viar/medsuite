import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { MalignantHyperthermiaInput, MalignantHyperthermiaResult } from "./schema";

export const almostCertainMhInput: MalignantHyperthermiaInput = {
  rigidity: "generalized-rigidity",
  muscleBreakdown: "ck-with-succinylcholine",
  respiratoryAcidosis: "etco2-controlled",
  temperatureIncrease: "rapid-increase",
  cardiacInvolvement: "none",
  hasBaseDeficitOver8: false,
  hasArterialPhBelow725: false,
  hasDantroleneResponse: false,
  familyHistory: "none",
  hasPersonalAnestheticHistory: false,
  hasElevatedRestingCk: false,
};

export const fixtures: ClinicalFixture<MalignantHyperthermiaInput, MalignantHyperthermiaResult>[] =
  [
    {
      id: "almost-certain-malignant-hyperthermia",
      label: "Achados clássicos intraoperatórios",
      input: almostCertainMhInput,
      expected: {
        title: "Hipertermia maligna",
        value: 60,
        unit: "pontos",
        tone: "danger",
        score: 60,
        probability: "almost-certain",
        metrics: [
          { label: "Categoria de probabilidade do evento", value: "quase certa" },
          {
            label: "História familiar (não pontuada no evento)",
            value: "nenhuma história familiar positiva informada",
          },
          {
            label: "Contexto de suscetibilidade",
            value: "nenhum indicador de suscetibilidade informado",
          },
        ],
        breakdown: [
          {
            label: "Rigidez muscular",
            value:
              "rigidez muscular generalizada sem calafrios por hipotermia, durante ou logo após anestesia inalatória",
            points: 15,
          },
          {
            label: "Lesão muscular/rabdomiólise",
            value: "CK >20.000 UI/L após anestesia com succinilcolina",
            points: 15,
          },
          {
            label: "Acidose respiratória",
            value: "PETCO2 >55 mmHg com ventilação controlada",
            points: 15,
          },
          { label: "Elevação de temperatura", value: "elevação rápida inapropriada", points: 15 },
          { label: "Acometimento cardíaco", value: "ausente", points: 0 },
          { label: "déficit de base >8 mEq/L", value: "não", points: 0 },
          { label: "pH arterial <7,25", value: "não", points: 0 },
          { label: "reversão rápida dos sinais de HM com dantroleno", value: "não", points: 0 },
        ],
        interpretation: {
          severity: "critical",
          summary:
            "Escala clínica de Larach para a probabilidade de que um evento perioperatório tenha sido hipertermia maligna: 60 pontos, categoria quase certa. A escala não confirma nem exclui suscetibilidade genética.",
          recommendationLevel: "urgent",
          recommendations: [
            "Se os achados forem atuais ou houver suspeita de crise, não aguarde a pontuação: interrompa os agentes-gatilho (anestésicos voláteis e succinilcolina), ventile com O₂ a 100%, acione ajuda, administre dantroleno IV e trate as complicações conforme protocolo de emergência local.",
          ],
          warnings: [
            {
              level: "danger",
              message:
                "Hipertermia maligna é emergência anestésica: a escala não deve atrasar dantroleno nem medidas de resgate, independentemente da pontuação.",
            },
            {
              level: "caution",
              message:
                "História familiar, história anestésica pessoal compatível e CK sérica basal são critérios de suscetibilidade da CGS e não aumentam a probabilidade calculada do evento. Encaminhe para unidade especializada (TCIV/IVCT ou genética, quando indicada); não trate esta tela como teste diagnóstico.",
            },
            {
              level: "caution",
              message:
                "Diferenciais incluem síndrome neuroléptica maligna, síndrome serotoninérgica, tireotoxicose, sepse/insolação, toxidromes e falhas de ventilação/equipamento; investigue em paralelo sem atrasar o tratamento se a suspeita de HM for alta.",
            },
          ],
        },
      },
    },
  ];
