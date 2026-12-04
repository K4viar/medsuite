import {
  type Entry,
  protocol,
  drug,
  renalRange,
  amoxicillinClavulanate,
  prednisone,
  dipyrone,
  ibuprofen,
  asthma,
  copd,
  kidney,
  migraine,
} from "./legacy";

export const general: readonly Entry[] = [
  protocol(
    "crise-asmatica",
    "Crise asmática leve a moderada",
    ["asma", "sibilância", "broncoespasmo", "dispneia"],
    "Pneumologia",
    "acute asthma attack or exacerbation (wheezing, bronchospasm, acute dyspnea in asthma)",
    "Reavaliar gravidade e resposta na primeira hora. Usar corticoide sistêmico se indicado pela gravidade ou resposta inicial. Rever tratamento controlador.",
    [
      drug(
        "sulfato de salbutamol",
        "beta-2 agonista de curta ação",
        400,
        "a cada 20 minutos, até 3 administrações",
        "primeira hora",
        {
          activeIngredients: ["salbutamol"],
          unit: "mcg",
          route: "inalatória",
          instructions:
            "Quatro jatos de 100 mcg com espaçador por administração. Reavaliar após cada ciclo.",
        },
      ),
      { ...prednisone, conditional: true },
    ],
    [asthma],
  ),
  protocol(
    "exacerbacao-dpoc",
    "Exacerbação de DPOC ambulatorial",
    ["DPOC", "dispneia", "escarro", "bronquite crônica"],
    "Pneumologia",
    "acute COPD exacerbation (DPOC, worsening dyspnea or purulent sputum in chronic lung disease)",
    "Confirmar gravidade e ajustar broncodilatador de resgate. Selecionar um antibiótico separadamente apenas quando houver indicação clínica.",
    [
      prednisone,
      drug("azitromicina", "macrolídeo", 500, "1 vez ao dia", "3 dias", {
        selection: "alternative",
      }),
      amoxicillinClavulanate("alternative"),
    ],
    [
      copd,
      "https://www.nice.org.uk/guidance/ng114/chapter/Recommendations",
      "https://africaguidelines.onehealthtrust.org/treatment/adult/acute-exacerbation-of-copd/",
    ],
  ),
  protocol(
    "hipertensao-inicial",
    "Hipertensão arterial sistêmica (HAS) inicial",
    ["HAS", "hipertensão", "pressão alta"],
    "Cardiologia e vascular",
    "uncontrolled or newly diagnosed hypertension (HAS, elevated blood pressure >=140/90 mmHg needing antihypertensive treatment initiation; NOT already controlled hypertension)",
    "Confirmar indicação, potássio e função renal antes do início. Reavaliar pressão, creatinina e potássio após a introdução.",
    [
      drug("losartana potássica", "BRA", 50, "1 vez ao dia", "uso contínuo com reavaliação", {
        activeIngredients: ["losartana"],
        pregnancy: "block",
        lactation: "review",
      }),
    ],
    [
      "https://linhasdecuidado.saude.gov.br/portal/hipertensao-arterial-sistemica-%28HAS%29-no-adulto/unidade-de-atencao-primaria/has-cronica/medicamentos-has-cronica",
    ],
  ),
  protocol(
    "diabetes-tipo-2-inicial",
    "Diabetes mellitus tipo 2 (DM2) inicial",
    ["DM2", "diabetes", "hiperglicemia", "metformina"],
    "Endocrinologia e eletrólitos",
    "newly diagnosed or uncontrolled type 2 diabetes mellitus (DM2 inicial, diabetes tipo 2 inicial, elevated HbA1c, or starting metformin therapy; NOT stable chronic diabetes on existing therapy)",
    "Confirmar DM2 e revisar risco de hipoperfusão, hipóxia ou lesão renal aguda antes de iniciar.",
    [
      drug(
        "cloridrato de metformina",
        "biguanida",
        500,
        "1 vez ao dia com a refeição",
        "uso contínuo com reavaliação",
        {
          activeIngredients: ["metformina"],
          pregnancy: "block",
          lactation: "block",
          renalRules: [
            {
              ...renalRange(
                "indexedEgfr",
                0,
                30,
                "Metformina contraindicada com TFGe abaixo de 30 mL/min/1,73 m².",
              ),
              action: "block",
            },
            {
              ...renalRange(
                "indexedEgfr",
                30,
                45,
                "Iniciar com metade da dose usual se clinicamente elegível. Confirmar apresentação fracionável e monitorar função renal mensalmente na titulação.",
              ),
              action: "adjust",
              dose: { value: 250, unit: "mg" },
            },
          ],
        },
      ),
    ],
    [
      "https://linhasdecuidado.saude.gov.br/portal/diabetes-mellitus-tipo-2-%28DM2%29-no-adulto/unidade-de-atencao-primaria/dm2-cronica/planejamento-terapeutico",
      "https://www.gov.br/saude/pt-br/assuntos/pcdt/d/diabete-melito-tipo-2.pdf/@@download/file",
    ],
  ),
  protocol(
    "refluxo-gastroesofagico",
    "Doença do refluxo gastroesofágico (DRGE)",
    ["DRGE", "refluxo", "pirose", "regurgitação"],
    "Gastroenterologia e hepatologia",
    "gastroesophageal reflux disease (DRGE, refluxo gastroesofágico, heartburn, pirose, acid regurgitation)",
    "Realizar teste terapêutico em sintomas típicos sem sinais de alarme. Reavaliar a necessidade após oito semanas.",
    [
      drug(
        "omeprazol",
        "inibidor da bomba de prótons",
        20,
        "1 vez ao dia, 30–60 minutos antes do desjejum",
        "8 semanas",
      ),
    ],
    ["https://pmc.ncbi.nlm.nih.gov/articles/PMC8754510/"],
  ),
  protocol(
    "enxaqueca-aguda",
    "Crise aguda de enxaqueca",
    ["enxaqueca", "cefaleia", "fotofobia"],
    "Neurologia",
    "acute migraine headache attack (enxaqueca, throbbing headache with photophobia or nausea)",
    "Confirmar crise habitual sem sinais de alarme. Selecionar o analgésico conforme resposta prévia e contraindicações.",
    [dipyrone(), ibuprofen("dose única se selecionado para a crise", "1 dia")],
    [migraine, kidney],
  ),
  protocol(
    "dor-musculoesqueletica",
    "Dor aguda musculoesquelética",
    ["mialgia", "entorse", "dor musculoesquelética", "lombalgia"],
    "Ortopedia e reumatologia",
    "musculoskeletal pain (dor no quadril, dor no tornozelo, dor lombar, dor articular, dor muscular, cervicalgia, entorse, or acute joint/muscle pain) needing analgesic treatment",
    "Excluir sinais de alarme. Selecionar paracetamol ou dipirona. Avaliar a necessidade do anti-inflamatório.",
    [
      drug("paracetamol", "analgésico não opioide", 500, "a cada 6 horas se dor", "até 3 dias"),
      dipyrone("alternative"),
      ibuprofen("a cada 8 horas se selecionado e houver dor", "até 3 dias"),
    ],
    [kidney, "https://www.acpjournals.org/doi/10.7326/M19-3602"],
  ),
  protocol(
    "gastroenterite-aguda",
    "Gastroenterite aguda com náuseas ou vômitos",
    ["gastroenterite", "diarreia", "náuseas", "vômitos", "desidratação"],
    "Gastroenterologia e hepatologia",
    "acute gastroenteritis (acute diarrhea, vomiting, nausea, oral rehydration)",
    "Classificar hidratação e aplicar o plano do Ministério da Saúde. Ondansetrona se houver vômitos persistentes durante o plano B supervisionado.",
    [
      drug(
        "sais para reidratação oral",
        "reidratante oral",
        200,
        "após cada evacuação líquida no plano A, conforme tolerância",
        "enquanto persistirem as perdas",
        {
          unit: "mL",
          instructions:
            "Preparar o sachê inteiro no volume de água indicado no rótulo. Oferecer em pequenos goles. Reavaliar para o plano B se houver desidratação.",
        },
      ),
      drug(
        "cloridrato de ondansetrona",
        "antagonista 5-HT3",
        8,
        "dose única se vômitos persistentes no plano B",
        "1 dia",
        {
          activeIngredients: ["ondansetrona"],
          conditional: true,
          pregnancy: "block",
          instructions:
            "Revisar QT, eletrólitos e medicamentos concomitantes antes da administração.",
        },
      ),
    ],
    [
      "https://www.gov.br/saude/pt-br/assuntos/saude-de-a-z/d/dda/publicacoes/manejo-do-paciente-com-diarreia-avaliacao-do-estado-do-paciente",
      "https://iris.who.int/bitstream/handle/10665/68535/WHO_CDS_IMAI_2004.1.pdf?sequence=1",
    ],
  ),
  protocol(
    "fibrilacao-atrial-nao-valvar",
    "Anticoagulação na fibrilação atrial não valvar",
    ["fibrilação atrial", "FA", "anticoagulação", "apixabana"],
    "Cardiologia e vascular",
    "non-valvular atrial fibrillation (fibrilação atrial, FA, irregular rhythm needing anticoagulation)",
    "Confirmar indicação, ausência de sangramento ativo, interações e ClCr antes de prescrever, conforme bula profissional.",
    [
      drug("apixabana", "anticoagulante", 5, "a cada 12 horas", "uso contínuo com reavaliação", {
        renameSus: false,
        pregnancy: "block",
        lactation: "block",
        renalRules: [
          {
            ...renalRange(
              "creatinineClearance",
              0,
              15,
              "ClCr abaixo de 15 mL/min. Rever a função renal e revisar anticoagulação com especialista.",
            ),
            action: "block",
          },
          {
            ...renalRange(
              "creatinineClearance",
              15,
              30,
              "ClCr entre 15 e 29 mL/min. Este protocolo requer revisão individual do risco hemorrágico.",
            ),
            action: "block",
          },
        ],
      }),
    ],
    ["https://www.pfizer.com.br/files/Eliquis_Profissional_de_Saude_33.pdf"],
  ),
];
