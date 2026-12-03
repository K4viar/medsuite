module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Fib4

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "fib-4"
def clinicalVersion := "2.0.0"

private def ageRange := NumberRange.fromNats 18 120
private def enzymeRange := NumberRange.fromNats 1 5000
private def plateletsRange := NumberRange.fromNats 1 2000

inductive Context where
  | sbdMasld | easlMasld | chronicHepatitisC
  deriving DecidableEq

def Context.key : Context → String
  | .sbdMasld => "masld-prediabetes-or-type2-diabetes"
  | .easlMasld => "masld-other"
  | .chronicHepatitisC => "chronic-hepatitis-c"

private def Context.label : Context → String
  | .sbdMasld => "MASLD/DHEM com pré-DM ou DM2 — SBD 2025"
  | .easlMasld => "MASLD/DHEM sem pré-DM ou DM2 — EASL 2024"
  | .chronicHepatitisC => "Hepatite C crônica — PCDT MS 2026"

structure Input where
  context : Context
  ageYears : Nat
  acuteIllness : Bool
  ast : JsonNum
  alt : JsonNum
  platelets : JsonNum

def parseInput (json : Value) : Option Input := do
  let context ← match json.getStr? "clinicalContext" with
    | some "masld-prediabetes-or-type2-diabetes" => some Context.sbdMasld
    | some "masld-other" => some Context.easlMasld
    | some "chronic-hepatitis-c" => some Context.chronicHepatitisC
    | _ => none
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let acute ← json.getBool? "hasAcuteIllness"
  let ast ← enzymeRange.read json "astUL"
  let alt ← enzymeRange.read json "altUL"
  let platelets ← plateletsRange.read json "platelets10e9L"
  return ⟨context, age.toNat, acute, ast, alt, platelets⟩

inductive Band where
  | low | indeterminate | high | limited
  deriving DecidableEq

def Context.lowerCutoff (context : Context) (age : Nat) : Float :=
  match context with
  | .sbdMasld => 1.3
  | .easlMasld => if 65 < age then 2 else 1.3
  | .chronicHepatitisC => 1.45

def classify (context : Context) (age : Nat) (score : Float) : Band :=
  if score < context.lowerCutoff age then
    if context ≠ .chronicHepatitisC ∧ age < 35 then .limited else .low
  else
    match context with
    | .sbdMasld => if score < 2.67 then .indeterminate else .high
    | .easlMasld => if score ≤ 2.67 then .indeterminate else .high
    | .chronicHepatitisC => if score < 3.25 then .indeterminate else .high

theorem easl_lower_cutoff_changes_only_after_65 (age : Nat) :
    (age ≤ 65 → Context.lowerCutoff .easlMasld age = 1.3) ∧
    (65 < age → Context.lowerCutoff .easlMasld age = 2) := by
  constructor
  · intro ageLimit
    simp [Context.lowerCutoff, Nat.not_lt_of_ge ageLimit]
  · intro ageLimit
    simp [Context.lowerCutoff, ageLimit]

theorem masld_low_scores_under_35_are_limited (context : Context) (age : Nat) (score : Float)
    (masld : context ≠ .chronicHepatitisC) (young : age < 35) (low : score < 1.3) :
    classify context age score = .limited := by
  have notOlder : age ≤ 65 := by omega
  cases context with
  | sbdMasld => simp [classify, Context.lowerCutoff, young, low]
  | easlMasld => simp [classify, (easl_lower_cutoff_changes_only_after_65 age).1 notOlder, young, low]
  | chronicHepatitisC => exact False.elim (masld rfl)

theorem sbd_high_risk_boundary (age : Nat) (score : Float) :
    classify .sbdMasld age score = .high ↔ ¬score < 1.3 ∧ ¬score < 2.67 := by
  by_cases young : age < 35 <;> by_cases lower : score < 1.3 <;> by_cases upper : score < 2.67 <;>
    simp [classify, Context.lowerCutoff, young, lower, upper]

theorem easl_high_risk_boundary (age : Nat) (score : Float) :
    classify .easlMasld age score = .high ↔ ¬score < Context.lowerCutoff .easlMasld age ∧ ¬score ≤ 2.67 := by
  by_cases young : age < 35 <;> by_cases lower : score < Context.lowerCutoff .easlMasld age <;>
    by_cases upper : score ≤ 2.67 <;> simp [classify, young, lower, upper]

theorem pcdt_high_risk_boundary (age : Nat) (score : Float) :
    classify .chronicHepatitisC age score = .high ↔ ¬score < 1.45 ∧ ¬score < 3.25 := by
  by_cases lower : score < 1.45 <;> by_cases upper : score < 3.25 <;>
    simp [classify, Context.lowerCutoff, lower, upper]

def Band.key : Band → String
  | .low => "low"
  | .indeterminate => "indeterminate"
  | .high => "high"
  | .limited => "limited"

private def Band.tone : Band → Tone
  | .low => .success
  | .indeterminate | .limited => .warning
  | .high => .danger

private def Band.severity : Band → Severity
  | .low => .low
  | .indeterminate | .limited => .moderate
  | .high => .high

private def classificationLabel (context : Context) (age : Nat) (band : Band) : String :=
  match context, band with
  | _, .limited => "baixa acurácia em MASLD antes dos 35 anos; requer avaliação alternativa"
  | .sbdMasld, .low => "baixa probabilidade (<1,30; via SBD 2025)"
  | .sbdMasld, .indeterminate => "investigação adicional indicada (1,30 a <2,67; via SBD 2025)"
  | .sbdMasld, .high => "alta probabilidade (≥2,67; via SBD 2025)"
  | .easlMasld, .low =>
    if 65 < age then "baixo risco (<2,00 para >65 anos; via EASL 2024)"
    else "baixo risco (<1,30 para 35-65 anos; via EASL 2024)"
  | .easlMasld, .indeterminate =>
    if 65 < age then "zona cinzenta (2,00-2,67 para >65 anos; via EASL 2024)"
    else "zona cinzenta (1,30-2,67 para 35-65 anos; via EASL 2024)"
  | .easlMasld, .high => "alto risco (>2,67; via EASL 2024)"
  | .chronicHepatitisC, .low => "baixa probabilidade de fibrose F2-F4 (<1,45; PCDT MS 2026)"
  | .chronicHepatitisC, .indeterminate => "zona cinzenta (1,45 a <3,25; PCDT MS 2026)"
  | .chronicHepatitisC, .high => "alta probabilidade de F3-F4 (≥3,25; PCDT MS 2026)"

private def recommendation (context : Context) (band : Band) : String :=
  match context, band with
  | _, .limited => "Não use esta categoria para excluir fibrose: em MASLD antes dos 35 anos, realize avaliação alternativa de fibrose."
  | .sbdMasld, .low => "Na via SBD 2025, FIB-4 <1,3 indica baixa probabilidade; mantenha seguimento clínico e reavaliação conforme o risco."
  | .sbdMasld, _ => "Na via SBD 2025, FIB-4 ≥1,3 indica investigação adicional com elastografia transitória."
  | .easlMasld, .low => "Na via EASL 2024, reavalie o FIB-4 em 1-3 anos enquanto persistir o perfil de risco para MASLD."
  | .easlMasld, .indeterminate => "Realize avaliação secundária, preferencialmente elastografia hepática; a estratégia pode ser adaptada ao contexto e aos recursos locais."
  | .easlMasld, .high => "Encaminhe para avaliação hepatológica e confirme a fibrose avançada com método não invasivo de segunda linha."
  | .chronicHepatitisC, .low => "No PCDT de hepatite C, o resultado indica baixa probabilidade de fibrose avançada, mas não altera a indicação de tratar a infecção confirmada."
  | .chronicHepatitisC, .indeterminate => "O PCDT classifica esta faixa como zona cinzenta; não atribua estágio de fibrose e considere avaliação não invasiva adicional."
  | .chronicHepatitisC, .high => "O PCDT indica alta probabilidade de F3-F4; organize avaliação especializada e confirmação do estadiamento."

private def Context.pathwayWarning : Context → String
  | .sbdMasld => "Via brasileira implementada: a SBD 2025 recomenda FIB-4 para todos os adultos com pré-DM/DM2 e elastografia transitória quando FIB-4 ≥1,3; a diretriz não cria exceção etária em >65 anos."
  | .easlMasld => "Via internacional implementada: EASL 2024 usa o limite inferior de 1,3 até 65 anos e 2,0 somente em pessoas com mais de 65 anos; >2,67 indica alto risco."
  | .chronicHepatitisC => "Via brasileira implementada: o PCDT de hepatite C de 2026 usa <1,45, zona cinzenta de 1,45 a <3,25 e alta probabilidade a partir de 3,25."

private def Context.limitationWarning : Context → String
  | .chronicHepatitisC => "O FIB-4 é uma triagem de probabilidade e não determina sozinho o estágio histológico; causas não hepáticas de AST, ALT ou plaquetopenia podem distorcer o resultado."
  | _ => "O FIB-4 é uma triagem de probabilidade, não diagnostica MASH nem determina sozinho o estágio histológico; causas não hepáticas de AST, ALT ou plaquetopenia podem distorcer o resultado."

private def ageWarnings (input : Input) : Array ClinicalWarning :=
  if input.context ≠ .chronicHepatitisC ∧ input.ageYears < 35 then
    #[{
      level := .caution
      message := "FIB-4 tem baixo desempenho em MASLD abaixo de 35 anos; um valor numericamente baixo não exclui fibrose avançada." }]
  else if input.context = .easlMasld ∧ 65 < input.ageYears then
    #[{
      level := .caution
      message := "A idade reduz a especificidade do FIB-4; o limite inferior de 2,0 em >65 anos reduz falsos positivos, mas não torna o teste confirmatório." }]
  else #[]

def rawFib4 (input : Input) : Float :=
  (Float.ofNat input.ageYears * input.ast.toFloat) / (input.platelets.toFloat * input.alt.toFloat.sqrt)

def calculate (input : Input) : SimpleClinicalResult :=
  let rawScore := rawFib4 input
  let score := floatRoundedToJsonNum rawScore 2
  let band := classify input.context input.ageYears rawScore
  let label := classificationLabel input.context input.ageYears band
  { title := "FIB-4"
    value := .num score
    tone := band.tone
    metrics := some #[
      { label := "Via clínica", value := .str input.context.label },
      { label := "Classificação", value := .str label }
    ]
    breakdown := some #[
      { label := "Idade", value := .num (JsonNum.ofNat input.ageYears), unit := some "anos" },
      { label := "AST", value := .num input.ast, unit := some "U/L" },
      { label := "ALT", value := .num input.alt, unit := some "U/L" },
      { label := "Plaquetas", value := .num input.platelets, unit := some "× 10⁹/L" },
      { label := "Doença aguda atual", value := .str "não" }
    ]
    interpretation := {
      severity := band.severity
      summary := s!"FIB-4 {formatInputNumber score}: {label}."
      recommendationLevel := if band = .low then .consider else .recommend
      recommendations := #[recommendation input.context band]
      warnings := #[{ level := .info, message := input.context.pathwayWarning }] ++ ageWarnings input ++
        #[{ level := .caution, message := input.context.limitationWarning }] }
    extraFields := #[("score", .num score), ("clinicalContext", .str input.context.key), ("riskBand", .str band.key)] }

theorem score_and_band_use_the_same_unrounded_formula (input : Input) :
    let raw := (Float.ofNat input.ageYears * input.ast.toFloat) / (input.platelets.toFloat * input.alt.toFloat.sqrt)
    (calculate input).value = .num (floatRoundedToJsonNum raw 2) ∧
    (calculate input).extraFields[2]? =
      some ("riskBand", .str (classify input.context input.ageYears raw).key) := by
  simp [calculate, rawFib4]

def acuteIllnessMessage :=
  "FIB-4 não aplicável durante doença aguda; aguarde estabilidade clínica ou use avaliação alternativa."

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "returned_score_and_band_use_same_unrounded_formula", "easl_age_65_cutoff_transition", "young_masld_low_values_are_limited", "sbd_upper_band_is_inclusive",
      "easl_upper_band_is_strict", "pcdt_upper_band_is_inclusive", "acute_illness_produces_no_score"
    ]
    unverifiedScope := #[
      "Sterling derived FIB-4 using HIV/HCV coinfection and >3.25. The HCV staging branch explicitly uses the Brazilian PCDT 2026 Quadro 8 (≥3.25), independently of post-cure follow-up criteria.",
      "SBD R2 uses ≥1.30 for secondary assessment without the EASL age-adjusted cutoff. The 2.67 split in the SBD branch describes the cited sequential model. Under-35 and acute-illness guardrails incorporate published MASLD guidance.",
      "Clinical selection and stability are caller assertions. Binary64 square root, multiplication, division and rounding are checked empirically. Histological stage is not determined by the score."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Confirme a aplicabilidade e informe idade, AST, ALT e plaquetas válidas."
  | some input =>
    if input.acuteIllness then errorEnvelope calculatorId clinicalVersion "INAPPLICABLE" acuteIllnessMessage
    else okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

theorem acute_illness_produces_no_score (json : Value) (input : Input)
    (parsed : parseInput json = some input) (acute : input.acuteIllness = true) :
    evaluateJson json = errorEnvelope calculatorId clinicalVersion "INAPPLICABLE" acuteIllnessMessage := by
  simp [evaluateJson, parsed, acute]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Sterling RK, et al. Hepatology. 2006;43:1317–1325. https://pubmed.ncbi.nlm.nih.gov/16729309/"
        url := "https://pubmed.ncbi.nlm.nih.gov/16729309/?dopt=Abstract"
        version := "Sterling et al. Hepatology. 2006;43(6):1317–1325" },
      { id := "reference-2"
        citation := "EASL–EASD–EASO clinical practice guidelines on MASLD, 2024, Fig. 2. https://easlcampus.eu/sites/default/files/2024-06/EASL_CPGs_on_MASLD.pdf"
        url := "https://easlcampus.eu/sites/default/files/2024-06/EASL_CPGs_on_MASLD.pdf"
        version := "2024" },
      { id := "reference-3"
        citation := "AASLD practice guidance on the clinical assessment and management of NAFLD, 2023, Fig. 2. https://pmc.ncbi.nlm.nih.gov/articles/PMC10735173/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC10735173/"
        version := "2023" },
      { id := "reference-4"
        citation := "Sociedade Brasileira de Diabetes, DHEM no diabetes tipo 2 e pré-diabetes, R1–R2. https://diretriz.diabetes.org.br/doenca-hepatica-esteatotica-metabolica-dhem/"
        url := "https://diretriz.diabetes.org.br/doenca-hepatica-esteatotica-metabolica-dhem/"
        version := "Diretriz SBD, edição 2026" },
      { id := "reference-5"
        citation := "Ministério da Saúde. PCDT de Hepatite C e Coinfecções, Portaria SCTIE/MS nº 39/2026, Quadro 8. https://www.gov.br/saude/pt-br/assuntos/pcdt/h/hepatite-c-coinfeccoes/view"
        url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/h/hepatite-c-coinfeccoes/view"
        version := "2026" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "FIB-4 = idade×AST/(plaquetas×√ALT), com idade em anos, enzimas em U/L e plaquetas em 10⁹/L; modelo original derivado em coinfecção HIV/HCV."
        sources := #[{ sourceId := "reference-1", locator := "Resumo: fórmula FIB-4 e população de derivação" }]
        declarations := #["MedCalc.Calculators.Fib4.calculate"]
        theorems := #["MedCalc.Calculators.Fib4.score_and_band_use_the_same_unrounded_formula"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Resumo primário de Sterling 2006 expõe a expressão, unidades e população. Não confirma a adoção posterior em MASLD nem os cortes atuais específicos de diretrizes." },
      { id := "classification-1"
        kind := .classification
        statement := "Os limiares dependem do contexto EASL/MASLD, SBD ou PCDT hepatite C; EASL eleva o corte inferior após 65 anos e limita interpretação de baixo escore antes de 35."
        sources := #[{ sourceId := "reference-2", locator := "EASL 2024, estratégia stepwise/Figura 2 e discussão sobre idade <35 e >65" }, { sourceId := "reference-4", locator := "SBD, recomendações R1–R2 e estudo de avaliação sequencial" }, { sourceId := "reference-5", locator := "PCDT 2026, Quadro 8 – caracterização da fibrose por APRI/FIB-4" }]
        declarations := #["MedCalc.Calculators.Fib4.Context.lowerCutoff", "MedCalc.Calculators.Fib4.classify"]
        theorems := #["MedCalc.Calculators.Fib4.easl_lower_cutoff_changes_only_after_65", "MedCalc.Calculators.Fib4.masld_low_scores_under_35_are_limited", "MedCalc.Calculators.Fib4.sbd_high_risk_boundary", "MedCalc.Calculators.Fib4.easl_high_risk_boundary", "MedCalc.Calculators.Fib4.pcdt_high_risk_boundary"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: EASL: 1,3, ou 2,0 após 65 anos; o intervalo 1,3–2,67 inclui as extremidades na figura. SBD: ≥1,3 para elastografia e ≥2,67 no estudo citado. O PCDT de hepatite C usa <1,45, 1,45–3,24 e ≥3,25." },
      { id := "domain-1"
        kind := .domain
        statement := "Doença aguda impede produzir FIB-4; o escore exige contexto clínico e avaliação complementar, sem diagnosticar fibrose por resultado isolado."
        sources := #[{ sourceId := "reference-3", locator := "AASLD, Figure 2 e legenda, frase sobre pacientes agudamente enfermos, limitação etária e avaliação secundária" }]
        declarations := #["MedCalc.Calculators.Fib4.acuteIllnessMessage", "MedCalc.Calculators.Fib4.evaluateJson"]
        theorems := #["MedCalc.Calculators.Fib4.acute_illness_produces_no_score"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: a orientação desaconselha FIB-4 em doença aguda e recomenda avaliação secundária em grupos específicos. Rejeitar a entrada nesse contexto é o modo como o aplicativo aplica a restrição." }
    ]
    publicDocs := #[
      { toolId := some "fib-4"
        method := "FIB-4 com três vias etiológicas explicitamente separadas."
        population := "Adultos com MASLD/DHEM, com ou sem pré-DM/DM2, ou hepatite C crônica. Doença aguda bloqueia o cálculo."
        variant := "Fórmula original com vias SBD, EASL e PCDT HCV. O código nomeia SBD 2025; a página oficial atual é edição 2026 e preserva os cortes consultados."
        calculation := "FIB-4 = idade × AST / (plaquetas × √ALT). A classificação usa o valor bruto; a exibição tem duas casas."
        thresholds := "Via SBD: <1,3 baixo; 1,3 a <2,67 indeterminado; ≥2,67 alto. Via EASL: corte inferior 1,3 até 65 anos e 2,0 acima de 65; alto >2,67. HCV: <1,45 baixo; 1,45 a <3,25 cinza; ≥3,25 alto. MASLD antes dos 35 anos com resultado baixo recebe classificação de acurácia limitada."
        interpretation := "Triagem para avaliação secundária, sem determinar histologia ou indicação isolada de tratamento."
        limitations := "Não usar durante doença aguda. AST, ALT e plaquetas podem variar por causas não hepáticas; os cortes HCV não devem ser transferidos para MASLD."
        inputs := #[
          { label := "Via clínica e doença aguda", unit := "categoria; sim/não" },
          { label := "Idade", unit := "anos", notes := some "Inteira, 18–120" },
          { label := "AST e ALT", unit := "U/L" },
          { label := "Plaquetas", unit := "10⁹/L" }
        ]
        sources := #[
          { id := "sterling2006"
            reference := .evidence "reference-1" (some "Sterling RK, et al. Hepatology. 2006;43:1317–1325.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário localizado, população HIV/HCV e escore não invasivo; comparação contemporânea complementada pelas diretrizes oficiais." },
          { id := "sbd-dhem2026"
            reference := .evidence "reference-4" (some "Sociedade Brasileira de Diabetes. Manejo da DHEM no DM2 e pré-diabetes, página atual edição 2026.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "R1/R2 e discussão dos cortes consultadas: rastreio em adultos com pré-DM/DM2, elastografia para FIB-4 ≥1,3, limite superior ≥2,67. O cabeçalho atual é edição 2026." },
          { id := "easl2024"
            reference := .evidence "reference-2" (some "EASL-EASD-EASO. Clinical Practice Guidelines on MASLD. 2024.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "PDF oficial: fórmulas FIB-4/NFS na página 10, algoritmo FIB-4 por idade e tabela de limites de NFS conferidos." },
          { id := "pcdt-hcv2026"
            reference := .publicContext "Ministério da Saúde. PCDT Hepatite C e Coinfecções, 2026, Quadro 8." (some "https://www.gov.br/saude/pt-br/assuntos/pcdt/h/hepatite-c-coinfeccoes/@@download/file")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "PDF oficial atual, Quadro 8 na página 23 conferido: <1,45, 1,45–3,24 e ≥3,25, com interpretações F2–F4/F3–F4." }
        ]
        correspondence :=
          { status := "matched"
            summary := "A equação original, os limites por idade e os cortes de cada via foram conferidos com EASL, SBD e Ministério da Saúde. Na via de hepatite C, o Quadro 8 inclui 3,25 no estrato superior." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let contextSchema := Schema.stringEnum (#[Context.sbdMasld, .easlMasld, .chronicHepatitisC].map Context.key)
  let bandSchema := Schema.stringEnum (#[Band.low, .indeterminate, .high, .limited].map Band.key)
  let scoreSchema := .obj #[("type", .str "number"), ("minimum", Value.ofNat 0)]
  { id := calculatorId
    name := "Escore FIB-4"
    category := "gastro-hepatology"
    description := "FIB-4 com vias separadas para MASLD/DHEM e hepatite C crônica"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Sterling RK, et al. Hepatology. 2006;43:1317–1325. https://pubmed.ncbi.nlm.nih.gov/16729309/",
      "EASL–EASD–EASO clinical practice guidelines on MASLD, 2024, Fig. 2. https://easlcampus.eu/sites/default/files/2024-06/EASL_CPGs_on_MASLD.pdf",
      "AASLD practice guidance on the clinical assessment and management of NAFLD, 2023, Fig. 2. https://pmc.ncbi.nlm.nih.gov/articles/PMC10735173/",
      "Sociedade Brasileira de Diabetes, DHEM no diabetes tipo 2 e pré-diabetes, R1–R2. https://diretriz.diabetes.org.br/doenca-hepatica-esteatotica-metabolica-dhem/",
      "Ministério da Saúde. PCDT de Hepatite C e Coinfecções, Portaria SCTIE/MS nº 39/2026, Quadro 8. https://www.gov.br/saude/pt-br/assuntos/pcdt/h/hepatite-c-coinfeccoes/view"
    ]
    inputSchemaJson := Schema.object #[
      ("clinicalContext", contextSchema), ("ageYears", ageRange.schema true), ("hasAcuteIllness", Schema.boolean),
      ("astUL", enzymeRange.schema), ("altUL", enzymeRange.schema), ("platelets10e9L", plateletsRange.schema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema), ("clinicalContext", contextSchema),
      ("riskBand", bandSchema)] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Fib4
