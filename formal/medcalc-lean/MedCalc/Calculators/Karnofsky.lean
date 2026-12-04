module

public import MedCalc.Types

public section

namespace MedCalc.Calculators.Karnofsky

open MedCalc.Json MedCalc.Types

def calculatorId := "performance-karnofsky-kps"
def clinicalVersion := "1.1.0"

inductive Status where
  | normal | minimalSymptoms | activityWithEffort | selfCare | occasionalAssistance
  | considerableAssistance | specialCare | severeDisability | activeSupport | dying | deceased
  deriving DecidableEq

def Status.reference : Status → Nat × String
  | .normal => (100, "100")
  | .minimalSymptoms => (90, "90")
  | .activityWithEffort => (80, "80")
  | .selfCare => (70, "70")
  | .occasionalAssistance => (60, "60")
  | .considerableAssistance => (50, "50")
  | .specialCare => (40, "40")
  | .severeDisability => (30, "30")
  | .activeSupport => (20, "20")
  | .dying => (10, "10")
  | .deceased => (0, "0")

def statuses : Array Status := #[
  .normal, .minimalSymptoms, .activityWithEffort, .selfCare, .occasionalAssistance,
  .considerableAssistance, .specialCare, .severeDisability, .activeSupport, .dying, .deceased
]

def parseStatus (code : String) : Option Status :=
  statuses.find? (·.reference.2 == code)

def deceasedContext : String :=
  "KPS 0 representa óbito; não use este valor como escore funcional de uma pessoa viva."

def calculate (status : Status) : SimpleClinicalResult :=
  let score := JsonNum.ofNat status.reference.1
  let (summary, severity, tone) : String × Severity × Tone := match status with
    | .normal => ("Normal, sem queixas, sem evidências de doença.", .none, .success)
    | .minimalSymptoms =>
      ("Capaz de fazer atividades habituais; mínimos sinais e sintomas da doença.", .none, .success)
    | .activityWithEffort =>
      ("Capaz de fazer atividades habituais com esforço; alguns sinais e sintomas da doença.", .low, .info)
    | .selfCare =>
      ("Capaz de cuidar de si mesmo. Incapaz de fazer atividades habituais ou trabalho ativo.", .low, .info)
    | .occasionalAssistance =>
      ("Necessita de assistência ocasional, mas é capaz de cuidar de suas necessidades.", .moderate, .warning)
    | .considerableAssistance =>
      ("Necessita de assistência considerável e cuidados médicos frequentes.", .moderate, .warning)
    | .specialCare => ("Incapaz; precisa de cuidados especiais e assistência.", .high, .danger)
    | .severeDisability =>
      ("Gravemente incapacitado; cuidados institucionais, hospitalares ou equivalentes são indicados, embora a morte não seja iminente.",
        .high, .danger)
    | .activeSupport =>
      ("Gravemente doente; cuidados institucionais, hospitalares ou equivalentes são indicados, com necessidade de tratamento com suporte ativo.",
        .critical, .danger)
    | .dying => ("Morrendo; processo de morte progredindo rapidamente.", .critical, .danger)
    | .deceased => ("Morto.", .critical, .danger)
  { title := "Karnofsky"
    value := .num score
    unit := some "%"
    tone := tone
    metrics := some #[{ label := "KPS", value := .str ("KPS " ++ status.reference.2) }]
    interpretation :=
      { severity := severity
        summary := summary
        recommendationLevel := .notApplicable
        recommendations := #[
          if status = .deceased then deceasedContext
          else "Use o KPS como linguagem funcional padronizada, junto com metas de cuidado, doença de base e trajetória clínica."
        ]
        warnings := #[
          { level := .info
            message := "O escore depende da observação funcional atual e pode mudar com intercorrências reversíveis." },
          { level := .caution
            message := "Este módulo usa os descritores da adaptação transcultural KPS-BR (2024), estudada em adultos em oncologia e cuidados paliativos. KPS e ECOG são instrumentos distintos e não intercambiáveis; equivalências publicadas são apenas aproximadas. A versão estudada não estabelece cortes universais para decisões terapêuticas." }
        ] }
    extraFields := #[("score", .num score)] }

theorem kps_br_category_order :
    statuses.map (·.reference.1) = #[100, 90, 80, 70, 60, 50, 40, 30, 20, 10, 0] := by
  simp [statuses, Status.reference]

theorem kps_br_status_round_trip (status : Status) :
    parseStatus status.reference.2 = some status := by
  cases status <;> decide

theorem ten_point_categories (status : Status) :
    status.reference.1 ≤ 100 ∧ status.reference.1 % 10 = 0 := by
  cases status <;> decide

theorem living_range (status : Status) : status ≠ .deceased ↔ 10 ≤ status.reference.1 := by
  cases status <;> decide

theorem zero_has_deceased_context (status : Status) :
    (calculate status).interpretation.recommendations = #[deceasedContext] ↔ status.reference.1 = 0 := by
  cases status <;> decide

theorem score_has_no_treatment_recommendation (status : Status) :
    (calculate status).interpretation.recommendationLevel = .notApplicable := by
  cases status <;> rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "kps_br_table_1_category_order",
      "input_codes_round_trip_to_source_categories",
      "scores_are_ten_point_categories_from_zero_to_one_hundred",
      "living_statuses_have_scores_at_least_ten",
      "deceased_context_iff_zero",
      "no_score_alone_determines_management"
    ]
    unverifiedScope := #[
      "The clinician selects the observed category. Portuguese descriptions paraphrase KPS-BR Table 1. The proofs do not establish measurement validity, clinical applicability or treatment eligibility.",
      "Severity and display tone are MedCalc presentation conventions. KPS-BR Table 1 defines functional categories and does not define these groups."
    ] }

def evaluateJson (input : Value) : Value :=
  match (input.getStr? "score").bind parseStatus with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Selecione um KPS válido."
  | some status => okEnvelope calculatorId clinicalVersion verification (calculate status).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Ferreira PCS, Moreira MN, Lourenço RA. Adaptação transcultural do instrumento Karnofsky Performance Status para o português do Brasil. Rev Col Bras Cir. 2024;51:e20243771. Tabela 1."
      url := "https://www.scielo.br/j/rcbc/a/YfRGLzMbbW39JspJDypBmfG/?lang=pt"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-2"
      citation := "Karnofsky DA, Abelmann WH, Craver LF, Burchenal JH. Cancer. 1948;1(4):634–656. DOI: 10.1002/1097-0142(194811)1:4<634::AID-CNCR2820010410>3.0.CO;2-L."
      url := "https://doi.org/10.1002/1097-0142(194811)1:4<634::AID-CNCR2820010410>3.0.CO;2-L"
      version := "Ano(s) explicitado(s) na referência: 1948" },
    { id := "reference-3"
      citation := "ECOG-ACRIN Cancer Research Group. Karnofsky Performance Status Scale. https://ecog-acrin.org/resources/ecog-performance-status/"
      url := "https://ecog-acrin.org/resources/ecog-performance-status/"
      version := "Edição não explicitada na bibliografia preservada; confirmação pendente" },
    { id := "reference-4"
      citation := "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro: INCA, 2022. Quadro 2, p. 39."
      url := "https://ninho.inca.gov.br/jspui/handle/123456789/11605"
      version := "2022, v. 1, Quadro 2" }
  ]
  claims := #[
    { id := "classification-1"
      kind := .classification
      statement := "Karnofsky usa onze categorias de 100 a 0 em passos de dez; a redação corresponde à adaptação KPS-BR 2024 e zero representa óbito."
      sources := #[{ sourceId := "reference-1", locator := "Tabela 1, versão-síntese da adaptação transcultural para o português do Brasil, escores 100 a 0" }, { sourceId := "reference-3", locator := "Tabela Comparing the ECOG Performance Status Scale and the Karnofsky Performance Status Scale" }]
      declarations := #["MedCalc.Calculators.Karnofsky.Status.reference", "MedCalc.Calculators.Karnofsky.statuses", "MedCalc.Calculators.Karnofsky.parseStatus", "MedCalc.Calculators.Karnofsky.deceasedContext"]
      theorems := #["MedCalc.Calculators.Karnofsky.kps_br_category_order", "MedCalc.Calculators.Karnofsky.kps_br_status_round_trip", "MedCalc.Calculators.Karnofsky.ten_point_categories", "MedCalc.Calculators.Karnofsky.living_range", "MedCalc.Calculators.Karnofsky.zero_has_deceased_context"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: A sequência completa desce de 100 a 0 em passos de dez. Os descritores KPS-BR para 70, 50, 10 e 0 distinguem autocuidado, assistência considerável, processo de morte e óbito. O estudo descreve a adaptação e a população avaliada." },
    { id := "recommendation-2"
      kind := .recommendation
      statement := "KPS isolado não determina tratamento; cores não constituem estratos prognósticos validados e o app não converte KPS automaticamente em ECOG."
      sources := #[]
      declarations := #["MedCalc.Calculators.Karnofsky.calculate"]
      theorems := #["MedCalc.Calculators.Karnofsky.score_has_no_treatment_recommendation"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. A observação de mortalidade em KPS 20 na amostra brasileira não pode ser apresentada como regra universal." }
  ]
  publicDocs := #[
    { toolId := some "performance-karnofsky-kps"
      method := "Karnofsky Performance Status em onze categorias de 100 a 0, em decrementos de 10, usando os descritores da adaptação transcultural brasileira KPS-BR."
      population := "Adultos em oncologia e cuidados paliativos. A adaptação KPS-BR 2024 foi estudada em população brasileira oncológica/paliativa; não autoriza extrapolação irrestrita para outros contextos."
      variant := "KPS-BR 2024, 100→0 em passos de 10; sem interpolação e sem conversão automática para ECOG."
      calculation := "Não há fórmula contínua: seleciona-se uma das onze categorias definidas. Valores intermediários como 55 não são válidos. O runtime preserva descritores KPS-BR para cada categoria."
      thresholds := "100 = normal; 90/80 = atividades habituais com sintomas mínimos/esforço; 70 = autocuidado preservado sem atividade habitual; 60/50 = necessidade crescente de assistência; 40/30/20 = incapacidade/doença grave com cuidados especiais; 10 = morrendo; 0 = morto. Não são bandas universais de tratamento."
      interpretation := "Use como linguagem funcional padronizada, documentando data/contexto e acompanhando trajetória. KPS e ECOG são instrumentos distintos; a tabela de comparação ECOG-ACRIN é aproximativa."
      limitations := "O score depende de julgamento observacional e do estado atual. A adaptação brasileira não cria cortes universais de elegibilidade ou prognóstico. KPS 0 representa óbito e não é um score funcional de pessoa viva."
      inputs := #[
        { label := "Categoria KPS", unit := "100, 90, 80, 70, 60, 50, 40, 30, 20, 10 ou 0%" }
      ]
      sources := #[
        { id := "kpsBrazil2024"
          reference := .evidence "reference-1" (some "Ferreira PCS, Moreira MN, Lourenço RA. Adaptação transcultural do instrumento Karnofsky Performance Status para o português do Brasil. Rev Col Bras Cir. 2024;51:e20243771. DOI: 10.1590/0100-6991e-20243771.") none
          role := "definition"
          supports := #["population", "inputs", "calculation", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabela KPS-BR conferida: 100 a 0 em decrementos de 10, com descritores que coincidem com o texto exibido pelo runtime." },
        { id := "kpsEcogCrosswalk"
          reference := .evidence "reference-3" (some "ECOG-ACRIN Cancer Research Group. ECOG Performance Status Scale: ECOG/Karnofsky comparison table.") none
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabela de comparação conferida apenas como aproximação contextual; não é usada pelo runtime para converter KPS em ECOG ou vice-versa." }
      ]
      correspondence :=
        { status := "matched"
          summary := "As onze categorias e descritores do runtime coincidem com a versão-síntese KPS-BR publicada em 2024." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := Value.obj #[
    ("type", .str "integer"), ("enum", .arr (statuses.map fun status => Value.ofNat status.reference.1))
  ]
  { id := calculatorId
    name := "Karnofsky Performance Status"
    category := "functional-palliative"
    description := "KPS-BR de 100 a 0 em decrementos de 10 pontos para adultos em oncologia e cuidados paliativos"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Ferreira PCS, Moreira MN, Lourenço RA. Adaptação transcultural do instrumento Karnofsky Performance Status para o português do Brasil. Rev Col Bras Cir. 2024;51:e20243771. Tabela 1.",
      "Karnofsky DA, Abelmann WH, Craver LF, Burchenal JH. Cancer. 1948;1(4):634–656. DOI: 10.1002/1097-0142(194811)1:4<634::AID-CNCR2820010410>3.0.CO;2-L.",
      "ECOG-ACRIN Cancer Research Group. Karnofsky Performance Status Scale. https://ecog-acrin.org/resources/ecog-performance-status/",
      "Instituto Nacional de Câncer. A avaliação do paciente em cuidados paliativos. Rio de Janeiro: INCA, 2022. Quadro 2, p. 39."
    ]
    inputSchemaJson := Schema.object #[("score", Schema.stringEnum (statuses.map (·.reference.2)))]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema)] (valueSchema := scoreSchema)
    evaluate := evaluateJson }

end MedCalc.Calculators.Karnofsky
