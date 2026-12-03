import type { ClinicalFixture } from "../../../../../shared/clinical/index";

import type { LawtonInput, LawtonResult } from "./schema";

export const fixtures: ClinicalFixture<LawtonInput, LawtonResult>[] = [
  {
    id: "partial-levels",
    label: "Níveis intermediários com pontuação original",
    input: {
      telephoneUse: "answers-only",
      shopping: "small-purchases-independent",
      foodPreparation: "ingredients-provided",
      housekeeping: "needs-help-all-tasks",
      laundry: "small-items-only",
      transportation: "public-with-companion",
      medicationManagement: "prearranged-doses",
      financialManagement: "daily-purchases-with-help",
    },
    expected: {
      title: "Lawton IADL",
      value: 5,
      unit: "pontos",
      tone: "warning",
      score: 5,
      maxScore: 8,
      breakdown: [
        { label: "Telefone", value: "Atende, mas não disca", points: 1 },
        { label: "Compras", value: "Faz pequenas compras sem ajuda", points: 0 },
        {
          label: "Preparo de alimentos",
          value: "Prepara refeições adequadas se receber os ingredientes",
          points: 0,
        },
        {
          label: "Tarefas domésticas",
          value: "Precisa de ajuda em todas as tarefas domésticas",
          points: 1,
        },
        { label: "Lavanderia", value: "Lava apenas peças pequenas", points: 1 },
        { label: "Transporte", value: "Usa transporte público quando acompanhado", points: 1 },
        {
          label: "Medicações",
          value: "Toma corretamente se as doses forem preparadas com antecedência",
          points: 0,
        },
        {
          label: "Finanças",
          value: "Faz compras diárias, mas precisa de ajuda com banco ou grandes compras",
          points: 1,
        },
      ],
      interpretation: {
        severity: "low",
        summary:
          "Lawton 5/8: 5 de 8 pontos; interprete os níveis funcionais no detalhamento por domínio.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Use o detalhamento por domínio e avaliações seriadas para planejar suporte conforme contexto social, cognição, segurança e metas de cuidado.",
        ],
        warnings: [
          {
            level: "info",
            message:
              "Versão moderna neutra por sexo: avalia os 8 domínios para todas as pessoas (0-8). A aplicação histórica pontuava homens em apenas 5 domínios, e versões brasileiras de três níveis (3-2-1) podem usar 9 perguntas e 9-27 pontos; essas variantes não devem ser comparadas diretamente.",
          },
          {
            level: "caution",
            message:
              "O Lawton-Brody não define faixas universais de gravidade. Interprete o maior nível funcional em cada domínio e a evolução longitudinal, não apenas o total. Não marque dependência apenas porque uma tarefa nunca fazia parte da rotina ou era feita por funcionários; confirme a capacidade provável. Ele mede AIVD em pessoas idosas e não substitui nem é intercambiável com ECOG ou KPS.",
          },
        ],
      },
    },
  },
];
