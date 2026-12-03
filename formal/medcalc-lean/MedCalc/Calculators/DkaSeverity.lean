module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.DkaSeverity

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "gravidade-da-cetoacidose-diabetica"
def clinicalVersion : String := "1.3.1"

inductive MentalStatus where
  | alert | drowsy | stuporComa

def MentalStatus.code : MentalStatus → String
  | .alert => "alert"
  | .drowsy => "drowsy"
  | .stuporComa => "stupor-coma"

def MentalStatus.label : MentalStatus → String
  | .alert => "Alerta"
  | .drowsy => "Sonolento"
  | .stuporComa => "Estupor/coma"

def MentalStatus.points : MentalStatus → Fin 4
  | .alert => 0
  | .drowsy => 2
  | .stuporComa => 3

def mentalOptions : Array MentalStatus := #[.alert, .drowsy, .stuporComa]

structure Input where
  isAdult : Bool
  hasKnownDiabetes : Bool
  glucoseMgDl : Option JsonNum
  betaHydroxybutyrateMmolL : JsonNum
  venousPh : JsonNum
  bicarbonateMmolL : JsonNum
  mentalStatus : MentalStatus

def glucoseRange : NumberRange := NumberRange.fromNats 0 2000
def ketoneRange : NumberRange := NumberRange.fromNats 0 20
def phRange : NumberRange := ⟨JsonNum.ofScaled 65 1, JsonNum.ofScaled 78 1⟩
def bicarbonateRange : NumberRange := NumberRange.fromNats 0 40

def parseInput (json : Value) : Option Input := do
  let glucoseMgDl ←
    if (json.getField? "glucoseMgDl").isNone then some none
    else (glucoseRange.read json "glucoseMgDl").map some
  let mentalCode ← json.getStr? "mentalStatus"
  return {
    isAdult := ← json.getBool? "isAdult"
    hasKnownDiabetes := ← json.getBool? "hasKnownDiabetes"
    glucoseMgDl
    betaHydroxybutyrateMmolL := ← ketoneRange.read json "betaHydroxybutyrateMmolL"
    venousPh := ← phRange.read json "venousPh"
    bicarbonateMmolL := ← bicarbonateRange.read json "bicarbonateMmolL"
    mentalStatus := ← mentalOptions.find? (·.code == mentalCode) }

def phAcidosis : ExactRat := ExactRat.ofJsonNum (JsonNum.ofScaled 73 1)
def phModerate : ExactRat := ExactRat.ofJsonNum (JsonNum.ofScaled 725 2)
def ketosis (ketones : JsonNum) : Bool := (ExactRat.ofJsonNum ketones).ge (ExactRat.ofNat 3)
def acidoticPh (ph : JsonNum) : Bool := (ExactRat.ofJsonNum ph).lt phAcidosis

structure Diagnostics where
  diabetesOrHyperglycemia : Bool
  ketosis : Bool
  acidosis : Bool

def diagnostics (input : Input) : Diagnostics :=
  { diabetesOrHyperglycemia := input.hasKnownDiabetes ||
      input.glucoseMgDl.any (fun glucose => (ExactRat.ofJsonNum glucose).ge (ExactRat.ofNat 200))
    ketosis := ketosis input.betaHydroxybutyrateMmolL
    acidosis := acidoticPh input.venousPh || (ExactRat.ofJsonNum input.bicarbonateMmolL).lt (ExactRat.ofNat 18) }

def Diagnostics.missing (d : Diagnostics) : List String :=
  [(d.diabetesOrHyperglycemia, "D (diabetes conhecido ou glicemia >=200 mg/dL)"),
    (d.ketosis, "K (beta-hidroxibutirato >=3 mmol/L)"),
    (d.acidosis, "A (pH venoso <7,30 e/ou bicarbonato <18 mmol/L)")].filterMap
      fun (met, label) => if met then none else some label

def phPoints (number : JsonNum) : Fin 4 :=
  let ph := ExactRat.ofJsonNum number
  if ph.lt (ExactRat.ofNat 7) then 3
  else if ph.le phModerate then 2
  else if ph.lt phAcidosis then 1
  else 0

def bicarbonatePoints (number : JsonNum) : Fin 4 :=
  let bicarbonate := ExactRat.ofJsonNum number
  if bicarbonate.lt (ExactRat.ofNat 10) then 3
  else if bicarbonate.lt (ExactRat.ofNat 15) then 2
  else if bicarbonate.le (ExactRat.ofNat 18) then 1
  else 0

def ketonePoints (number : JsonNum) : Fin 4 :=
  if (ExactRat.ofJsonNum number).gt (ExactRat.ofNat 6) then 3
  else if ketosis number then 1
  else 0

def clinicalSeverityIndex (input : Input) : Nat :=
  max (max (phPoints input.venousPh).val (bicarbonatePoints input.bicarbonateMmolL).val)
    (max (ketonePoints input.betaHydroxybutyrateMmolL).val input.mentalStatus.points.val)

inductive Classification where
  | mild | moderate | severe
  deriving DecidableEq

def classify (index : Nat) : Classification :=
  if 3 ≤ index then .severe else if index = 2 then .moderate else .mild

def Classification.label : Classification → String
  | .mild => "leve"
  | .moderate => "moderada"
  | .severe => "grave"

def Classification.code : Classification → String
  | .mild => "mild"
  | .moderate => "moderate"
  | .severe => "severe"

def Classification.tone : Classification → Tone
  | .mild => .info
  | .moderate => .warning
  | .severe => .danger

def Classification.severity : Classification → Severity
  | .mild => .low
  | .moderate => .moderate
  | .severe => .critical

def Classification.care : Classification → String
  | .mild => "enfermaria/observação"
  | .moderate => "unidade intermediária"
  | .severe => "UTI"

def calculate (input : Input) : SimpleClinicalResult :=
  let index := clinicalSeverityIndex input
  let classification := classify index
  { title := "Gravidade da DKA"
    value := .str classification.label
    tone := classification.tone
    metrics := some #[
      { label := "Critérios diagnósticos D/K/A", value := .str "atendidos" },
      { label := "Nível de cuidado sugerido", value := .str classification.care }
    ]
    breakdown := some #[
      { label := "β-hidroxibutirato", value := .num input.betaHydroxybutyrateMmolL, unit := some "mmol/L"
        points := some (JsonNum.ofNat (ketonePoints input.betaHydroxybutyrateMmolL).val) },
      { label := "pH venoso", value := .num input.venousPh
        points := some (JsonNum.ofNat (phPoints input.venousPh).val) },
      { label := "Bicarbonato", value := .num input.bicarbonateMmolL, unit := some "mmol/L"
        points := some (JsonNum.ofNat (bicarbonatePoints input.bicarbonateMmolL).val) },
      { label := "Estado mental", value := .str input.mentalStatus.label
        points := some (JsonNum.ofNat input.mentalStatus.points.val) }
    ]
    interpretation :=
      { severity := classification.severity
        summary := s!"Cetoacidose diabética {classification.label} pelo pior marcador informado, após confirmação dos critérios D/K/A."
        recommendationLevel := .urgent
        recommendations := #[
          "Critérios de CAD preenchidos: providencie avaliação e tratamento urgentes conforme protocolo adulto e monitorização seriada.",
          "Use junto com anion gap, potássio, osmolalidade, volemia, gatilho da DKA e protocolo institucional."
        ]
        warnings := #[
          { level := .caution
            message := "Esta via implementa a classificação inicial do consenso internacional de 2024 para adultos; os cortes não são validados para cetoacidose diabética pediátrica." },
          { level := .caution
            message := "O capítulo de CAD da SBD, revisado em março de 2023, usa glicose >200 mg/dL, pH venoso <7,30 e/ou bicarbonato <15 mEq/L para o diagnóstico e baseia a gravidade principalmente no pH venoso. No Brasil, confronte este resultado com a SBD e o protocolo local." },
          { level := .caution
            message := "Glicemia normal não exclui CAD em pessoa com diabetes conhecido (por exemplo, durante gestação, jejum, doença aguda ou uso de inibidor de SGLT2); confirme cetonemia e acidose e siga o protocolo específico." },
          { level := .caution
            message := "A classificação resume gravidade inicial; deterioração neurológica, choque, hipocalemia ou comorbidades podem exigir cuidado superior." }
        ] }
    extraFields := #[("severityIndex", Value.ofNat index), ("classification", .str classification.code)] }

theorem all_dka_criteria_required (diagnostic : Diagnostics) :
    diagnostic.missing = [] ↔ diagnostic.diabetesOrHyperglycemia = true ∧
      diagnostic.ketosis = true ∧ diagnostic.acidosis = true := by
  rcases diagnostic with ⟨diabetes, ketosis, acidosis⟩
  cases diabetes <;> cases ketosis <;> cases acidosis <;> decide

theorem known_diabetes_allows_missing_glucose (input : Input) :
    (diagnostics { input with hasKnownDiabetes := true, glucoseMgDl := none }).diabetesOrHyperglycemia = true := rfl

theorem unknown_diabetes_requires_glucose (input : Input) :
    (diagnostics { input with hasKnownDiabetes := false, glucoseMgDl := none }).diabetesOrHyperglycemia = false := rfl

theorem bicarbonate_exactly_18_is_mild_but_not_diagnostic_alone (input : Input) :
    (bicarbonatePoints (JsonNum.ofNat 18)).val = 1 ∧
    (diagnostics { input with venousPh := JsonNum.ofScaled 73 1, bicarbonateMmolL := JsonNum.ofNat 18 }).acidosis = false := by
  constructor
  · decide
  · simp [diagnostics, acidoticPh, phAcidosis, ExactRat.lt, ExactRat.ofNat, ExactRat.ofJsonNum, JsonNum.ofNat]

theorem diagnostic_ketosis_bounds_index (input : Input)
    (positiveKetosis : (diagnostics input).ketosis = true) :
    1 ≤ clinicalSeverityIndex input ∧ clinicalSeverityIndex input ≤ 3 := by
  have phBound := (phPoints input.venousPh).isLt
  have bicarbonateBound := (bicarbonatePoints input.bicarbonateMmolL).isLt
  have ketoneBound := (ketonePoints input.betaHydroxybutyrateMmolL).isLt
  have mentalBound := input.mentalStatus.points.isLt
  have ketoneLow : 1 ≤ (ketonePoints input.betaHydroxybutyrateMmolL).val := by
    have positive := positiveKetosis
    change ketosis input.betaHydroxybutyrateMmolL = true at positive
    simp [ketonePoints, positive]
    split <;> decide
  unfold clinicalSeverityIndex
  omega

theorem severe_iff_any_severe_marker (input : Input) :
    classify (clinicalSeverityIndex input) = .severe ↔
      (phPoints input.venousPh).val = 3 ∨ (bicarbonatePoints input.bicarbonateMmolL).val = 3 ∨
      (ketonePoints input.betaHydroxybutyrateMmolL).val = 3 ∨ input.mentalStatus.points.val = 3 := by
  have phBound := (phPoints input.venousPh).isLt
  have bicarbonateBound := (bicarbonatePoints input.bicarbonateMmolL).isLt
  have ketoneBound := (ketonePoints input.betaHydroxybutyrateMmolL).isLt
  have mentalBound := input.mentalStatus.points.isLt
  unfold classify
  split
  · rename_i high
    unfold clinicalSeverityIndex at high
    simp only [true_iff]
    omega
  · rename_i lower
    unfold clinicalSeverityIndex at lower
    split <;> simp_all <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["d_k_a_all_required", "absent_glucose_allowed_with_known_diabetes_only",
      "bicarbonate_18_mild_marker_and_not_diagnostic_at_ph_7_3",
      "confirmed_ketosis_bounds_severity_index_one_to_three", "severe_any_severe_marker"]
    unverifiedScope := #[
      "This adult 2024 pathway uses quantitative blood beta-hydroxybutyrate, measured venous pH and bicarbonate, and does not implement the urine ketone diagnostic alternative.",
      "Worst supplied marker is the app's operation for discordant values. The consensus permits discordant categories and leaves care setting to clinical judgment.",
      "The Brazilian SBD chapter has distinct glucose and bicarbonate thresholds and pH-based grading. The app applies the 2024 international pathway.",
      "Pregnancy-specific, pediatric and special-population pathways, alternate causes of ketonemia/acidosis and treatment decisions are outside scope."
    ] }

def evaluateParsed (input : Input) : Value :=
  let fail := errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
  if !input.isAdult then
    fail "Esta tabela de gravidade segue o consenso adulto de 2024 e não deve ser aplicada à cetoacidose diabética pediátrica."
  else
    match (diagnostics input).missing with
    | [] => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
    | missing => fail s!"Não classificar gravidade: critério(s) diagnóstico(s) ausente(s): {String.intercalate "; " missing}."

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Confirme que o paciente é adulto; informe diabetes conhecido e, quando necessário, glicemia; complete também beta-hidroxibutirato, pH venoso, bicarbonato e estado mental."
  | some input => evaluateParsed input

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Umpierrez GE, et al. Diabetes Care. 2024;47(8):1257-1275. DOI: 10.2337/dci24-0032. Figura 2, Tabela 2."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC11272983/"
        version := "Consenso ADA/EASD/JBDS/AACE/DTS 2024; Diabetes Care 47:1257–1275" },
      { id := "reference-2"
        citation := "ADA. Standards of Care in Diabetes—2026, §16. DOI: 10.2337/dc26-S016."
        url := "https://doi.org/10.2337/dc26-S016"
        version := "2026" },
      { id := "reference-3"
        citation := "Sociedade Brasileira de Diabetes. Diagnóstico e tratamento da cetoacidose diabética. Revisão de 27/03/2023. DOI: 10.29327/5238993.2023-6."
        url := "https://diretriz.diabetes.org.br/diagnostico-e-tratamento-da-cetoacidose-diabetica/"
        version := "2023" }
    ]
    claims := #[
      { id := "domain-1"
        kind := .domain
        statement := "CAD requer diabetes conhecida ou glicose ≥200 mg/dL, cetose e acidose; doença conhecida admite glicose ausente, mas dados insuficientes não confirmam CAD."
        sources := #[{ sourceId := "reference-1", locator := "Seção Diagnostic criteria for DKA, Figura 2A, domínio D, K e A" }, { sourceId := "reference-2", locator := "Tabela 16.1, critérios diagnósticos de CAD e EHH" }]
        declarations := #["MedCalc.Calculators.DkaSeverity.diagnostics", "MedCalc.Calculators.DkaSeverity.Diagnostics.missing", "MedCalc.Calculators.DkaSeverity.ketosis", "MedCalc.Calculators.DkaSeverity.acidoticPh", "MedCalc.Calculators.DkaSeverity.evaluateParsed"]
        theorems := #["MedCalc.Calculators.DkaSeverity.all_dka_criteria_required", "MedCalc.Calculators.DkaSeverity.known_diabetes_allows_missing_glucose", "MedCalc.Calculators.DkaSeverity.unknown_diabetes_requires_glucose", "MedCalc.Calculators.DkaSeverity.bicarbonate_exactly_18_is_mild_but_not_diagnostic_alone"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: A CAD requer os três domínios. A glicemia ≥200 mg/dL pode ser substituída por história conhecida de diabetes; β-hidroxibutirato ≥3 mmol/L e acidose por pH <7,3 ou bicarbonato <18 são avaliados separadamente. O módulo de gravidade exige β-hidroxibutirato quantitativo." },
      { id := "classification-1"
        kind := .classification
        statement := "A Tabela 2 estratifica CAD por β-hidroxibutirato, pH, bicarbonato e consciência: grave inclui cetonas >6, pH <7,0, HCO₃ <10 ou estupor/coma; o nível de cuidado depende também da avaliação clínica."
        sources := #[{ sourceId := "reference-1", locator := "Table 2, DKA classification and suggested level of care by severity; nota da tabela" }]
        declarations := #["MedCalc.Calculators.DkaSeverity.phPoints", "MedCalc.Calculators.DkaSeverity.bicarbonatePoints", "MedCalc.Calculators.DkaSeverity.ketonePoints", "MedCalc.Calculators.DkaSeverity.clinicalSeverityIndex", "MedCalc.Calculators.DkaSeverity.classify", "MedCalc.Calculators.DkaSeverity.Classification.care"]
        theorems := #["MedCalc.Calculators.DkaSeverity.diagnostic_ketosis_bounds_index", "MedCalc.Calculators.DkaSeverity.severe_iff_any_severe_marker"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Tabela primária do consenso 2024 lida por indexação PMC. Conferidos os limites de gravidade e a ressalva de que nem todos os achados precisam coexistir. A regra computacional de escolher o marcador mais grave permanece explícita no módulo." },
      { id := "discordant-severity-markers"
        kind := .classification
        statement := "Quando os marcadores de gravidade discordam, a aplicação apresenta a faixa do pior deles."
        sources := #[{ sourceId := "reference-1", locator := "Nota da Tabela 2: os critérios nem sempre coexistem e a escolha do nível de cuidado é clínica" }]
        declarations := #["MedCalc.Calculators.DkaSeverity.clinicalSeverityIndex", "MedCalc.Calculators.DkaSeverity.classify"]
        theorems := #["MedCalc.Calculators.DkaSeverity.severe_iff_any_severe_marker"]
        support := .projectDecision
        notes := "A seleção automática do pior achado expressa uma convenção conservadora da interface. A diretriz não fixa um algoritmo de desempate para todos os perfis discordantes." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "A interpretação conserva o consenso internacional adulto de 2024 e assinala diferenças em relação à via brasileira SBD; não extrapola para pediatria."
        sources := #[{ sourceId := "reference-1", locator := "Tabela 2 e seção Diagnóstico, gradação pelo estado mental, cetonas e acidose" }, { sourceId := "reference-3", locator := "Diagnóstico, critérios diagnósticos e classificação de gravidade pelo pH venoso" }]
        declarations := #["MedCalc.Calculators.DkaSeverity.calculate", "MedCalc.Calculators.DkaSeverity.evaluateParsed"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: O capítulo da SBD usa glicemia >200 mg/dL, pH venoso <7,3 ou bicarbonato <15 mEq/L; o consenso internacional aceita diabetes prévia e adota HCO₃ <18. A aplicação executa a via internacional adulta." }
    ]
    publicDocs := #[
      { toolId := some "gravidade-da-cetoacidose-diabetica"
        method := "Gate diagnóstico D/K/A seguido da classificação inicial de gravidade da CAD adulta pelo consenso internacional 2024, usando o pior marcador disponível."
        population := "Adultos. O runtime rejeita explicitamente população pediátrica; gestação/SGLT2 e cenários especiais exigem protocolo próprio."
        variant := "Consenso internacional adulto ADA/EASD/JBDS/AACE/DTS 2024."
        calculation := "Primeiro exige D: diabetes conhecido ou glicose ≥200; K: β-OHB ≥3; A: pH <7,30 ou bicarbonato <18. Depois atribui índice pelo pior de cetona/pH/bicarbonato/estado mental: 1 leve, 2 moderada, 3 grave."
        thresholds := "Leve: β-OHB 3–6, pH >7,25–<7,30, HCO₃ 15–18, alerta. Moderada: β-OHB 3–6, pH 7,00–7,25, HCO₃ 10–<15, alerta/sonolento. Grave: β-OHB >6, pH <7,00, HCO₃ <10, estupor/coma. Nem todos os marcadores precisam estar na mesma coluna; prevalece o pior."
        interpretation := "Classificação inicial pode apoiar nível de cuidado, mas localização final é decisão clínica. O resultado é emitido somente após D/K/A completos."
        limitations := "Não substitui manejo de fluidos, insulina, potássio, osmolalidade ou gatilho. O pathway SBD disponível usa critérios diagnósticos diferentes em alguns limites; não misturar tabelas. Deterioração clínica pode exigir nível superior ao sugerido."
        inputs := #[
          { label := "Adulto", unit := "Sim/Não" },
          { label := "Diabetes previamente conhecido", unit := "Sim/Não" },
          { label := "Glicose plasmática", unit := "mg/dL", notes := some "Pode ser omitida somente quando diabetes conhecido já satisfaz D" },
          { label := "β-hidroxibutirato", unit := "mmol/L" },
          { label := "pH venoso", unit := "sem unidade" },
          { label := "Bicarbonato", unit := "mmol/L" },
          { label := "Estado mental", unit := "alerta/sonolento/estupor-coma" }
        ]
        sources := #[
          { id := "dka2024"
            reference := .evidence "reference-1" (some "Umpierrez GE, et al. Hyperglycemic Crises in Adults With Diabetes: A Consensus Report. Diabetes Care. 2024;47:1257–1275.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Critérios D/K/A e tabela de gravidade conferidos integralmente: diabetes conhecido ou glicose ≥200, β-OHB ≥3, pH <7,30 ou bicarbonato <18; matriz leve/moderada/grave por cetona, pH, bicarbonato e estado mental." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Gate D/K/A, limites de gravidade e estados mentais correspondem à tabela do consenso 2024 selecionada." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array Classification := #[.mild, .moderate, .severe]
  { id := calculatorId
    name := "Gravidade da Cetoacidose Diabética"
    category := "endocrine-metabolic-nutrition"
    description := "Confirma a tríade D/K/A e classifica a gravidade da DKA adulta"
    clinicalVersion := clinicalVersion
    references := #[
      "Umpierrez GE, et al. Diabetes Care. 2024;47(8):1257-1275. DOI: 10.2337/dci24-0032. Figura 2, Tabela 2.",
      "ADA. Standards of Care in Diabetes—2026, §16. DOI: 10.2337/dc26-S016.",
      "Sociedade Brasileira de Diabetes. Diagnóstico e tratamento da cetoacidose diabética. Revisão de 27/03/2023. DOI: 10.29327/5238993.2023-6."
    ]
    verification := verification
    inputSchemaJson := Schema.object #[
      ("isAdult", Schema.boolean), ("hasKnownDiabetes", Schema.boolean),
      ("betaHydroxybutyrateMmolL", ketoneRange.schema), ("venousPh", phRange.schema),
      ("bicarbonateMmolL", bicarbonateRange.schema),
      ("mentalStatus", Schema.stringEnum (mentalOptions.map MentalStatus.code))
    ] #[("glucoseMgDl", glucoseRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("severityIndex", (NumberRange.fromNats 1 3).schema true),
      ("classification", Schema.stringEnum (bands.map Classification.code))] (Schema.stringEnum (bands.map Classification.label))
    evaluate := evaluateJson }

end MedCalc.Calculators.DkaSeverity
