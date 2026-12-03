module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Lille

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "modelo-de-risco-de-lille"
def clinicalVersion := "2.1.0"

private def ageRange := NumberRange.fromNats 18 100
private def albuminRange := NumberRange.fromNats 1 7
private def bilirubinRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 45⟩
private def prothrombinTimeRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 100⟩

inductive Day where
  | four | seven

def Day.number : Day → Nat
  | .four => 4
  | .seven => 7

theorem accepted_assessment_days (day : Day) : day.number = 4 ∨ day.number = 7 := by cases day <;> decide

structure Input where
  ageYears : Nat
  day : Day
  albumin : JsonNum
  bilirubinDay0 : JsonNum
  bilirubinFollowUp : JsonNum
  prothrombinTime : JsonNum
  renalInsufficiency : Bool

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let day ← match (json.getNum? "assessmentDay").bind JsonNum.toInt? with
    | some 4 => some Day.four
    | some 7 => some Day.seven
    | _ => none
  let albumin ← albuminRange.read json "albuminGDl"
  let biliDay0 ← bilirubinRange.read json "bilirubinDay0MgDl"
  let biliFollowUp ← bilirubinRange.read json "bilirubinFollowUpMgDl"
  let prothrombinTime ← prothrombinTimeRange.read json "prothrombinTimeSeconds"
  let renalInsufficiency ← json.getBool? "hasRenalInsufficiency"
  return ⟨age.toNat, day, albumin, biliDay0, biliFollowUp, prothrombinTime, renalInsufficiency⟩

def renalPenaltyThousandths (renalInsufficiency : Bool) : Nat :=
  if renalInsufficiency then 206 else 0

theorem renal_insufficiency_contributes_only_when_present :
    renalPenaltyThousandths false = 0 ∧ renalPenaltyThousandths true = 206 := by decide

private def predictor (input : Input) : Float :=
  let albuminGL := input.albumin.toFloat * 10
  let bilirubinDay0UmolL := input.bilirubinDay0.toFloat * 17.1
  let bilirubinFollowUpUmolL := input.bilirubinFollowUp.toFloat * 17.1
  let bilirubinChangeUmolL := bilirubinDay0UmolL - bilirubinFollowUpUmolL
  let renalPenalty := Float.ofNat (renalPenaltyThousandths input.renalInsufficiency) / 1000
  3.19 - 0.101 * Float.ofNat input.ageYears + 0.147 * albuminGL + 0.0165 * bilirubinChangeUmolL -
    renalPenalty - 0.0065 * bilirubinDay0UmolL - 0.0096 * input.prothrombinTime.toFloat

private def probability (linearPredictor : Float) : Float :=
  if 0 ≤ linearPredictor then
    let odds := (-linearPredictor).exp
    odds / (1 + odds)
  else 1 / (1 + linearPredictor.exp)

inductive Response where
  | responder | nonResponder
  deriving DecidableEq

def nonResponseCutoff : Float := 0.45

def classify (score : Float) : Response :=
  if nonResponseCutoff ≤ score then .nonResponder else .responder

theorem nonresponse_iff_raw_score_at_or_above_cutoff (score : Float) :
    classify score = .nonResponder ↔ nonResponseCutoff ≤ score := by
  by_cases high : nonResponseCutoff ≤ score <;> simp [classify, high]

theorem responder_iff_raw_score_does_not_reach_cutoff (score : Float) :
    classify score = .responder ↔ ¬nonResponseCutoff ≤ score := by
  by_cases high : nonResponseCutoff ≤ score <;> simp [classify, high]

private def Response.key : Response → String
  | .responder => "responder"
  | .nonResponder => "non-responder"

private def Response.label : Response → String
  | .responder => "resposta provável (Lille bruto < 0,45)"
  | .nonResponder => "não resposta provável (Lille bruto ≥ 0,45)"

private def Response.tone : Response → Tone
  | .responder => .success
  | .nonResponder => .danger

private def Day.timingWarning : Day → String
  | .four => "O Lille D4 é uma alternativa validada retrospectivamente e reconhecida pela ACG 2024; o modelo original foi derivado com bilirrubina no D7."
  | .seven => "A bilirrubina de seguimento deve corresponder ao D7 da corticoterapia, e não ao sétimo dia da internação."

private def Response.recommendation : Response → String
  | .responder => "Reavalie infecção, sangramento, função renal e demais contraindicações antes de manter o plano de corticoide com a equipe assistente."
  | .nonResponder => "Reavalie a corticoterapia com hepatologia; a ACG 2024 recomenda suspendê-la quando Lille > 0,45 e discutir alternativas, complicações e elegibilidade para transplante."

def calculate (input : Input) : SimpleClinicalResult :=
  let rawScore := probability (predictor input)
  let score := floatRoundedToJsonNum rawScore 3
  let response := classify rawScore
  let deltaBilirubin := floatRoundedToJsonNum (input.bilirubinDay0.toFloat - input.bilirubinFollowUp.toFloat) 2
  { title := "Modelo de Lille"
    value := .num score
    tone := response.tone
    metrics := some #[
      { label := "Categoria", value := .str response.label },
      { label := s!"Δ bilirrubina D0–D{input.day.number}", value := .num deltaBilirubin, unit := some "mg/dL" }
    ]
    breakdown := some #[
      { label := "Idade", value := .str s!"{input.ageYears} anos" },
      { label := "Albumina D0", value := .str s!"{formatInputNumber input.albumin} g/dL" },
      { label := "Bilirrubina D0", value := .str s!"{formatInputNumber input.bilirubinDay0} mg/dL" },
      { label := s!"Bilirrubina D{input.day.number}", value := .str s!"{formatInputNumber input.bilirubinFollowUp} mg/dL" },
      { label := "TP D0", value := .str s!"{formatInputNumber input.prothrombinTime} s" },
      { label := "Insuficiência renal no D0", value := .str (if input.renalInsufficiency then "sim" else "não") }
    ]
    interpretation := {
      severity := if response = .nonResponder then .high else .low
      summary := s!"Lille {formatInputNumber score} no D{input.day.number}: {response.label}."
      recommendationLevel := if response = .nonResponder then .recommend else .consider
      recommendations := #[response.recommendation]
      warnings := #[
        { level := .caution, message := input.day.timingWarning },
        { level := .info
          message := "O limite binário ≥ 0,45 segue Louvet; a Portaria GM/MS nº 8.041/2025 usa o mesmo limite no critério brasileiro de transplante, enquanto a redação resumida da ACG 2024 usa > 0,45 para suspender corticoide. O D4 é sustentado por Garcia-Saenz-de-Sicilia e pela ACG, não por uma validação temporal específica da Portaria." },
        { level := .info
          message := "O corte binário de 0,45 não deve ser confundido com 0,56, usado em outra estratificação para resposta nula." }
      ] }
    extraFields := #[("score", .num score), ("assessmentDay", Value.ofNat input.day.number), ("responseCategory", .str response.key)] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "assessment_days_are_d4_or_d7", "binary_renal_penalty_is_0_or_0_206", "inclusive_nonresponse_boundary",
      "classification_uses_the_unrounded_raw_score"
    ]
    unverifiedScope := #[
      "Louvet derived the D7 model in adults with severe alcohol-associated hepatitis already treated with corticosteroids. D4 is a retrospectively validated alternative. The app uses prothrombin time in seconds and the caller determines baseline renal insufficiency.",
      "The binary ≥0.45 category is distinct from the ACG's summarized >0.45 corticosteroid stopping recommendation, other response bands at 0.56, and the full Brazilian transplant listing criteria.",
      "Conversion of the two bilirubin values before subtraction, predictor, binary64 exponential and display rounding are checked empirically. The probability is not an individualized survival prediction."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe o momento D4 ou D7, idade, dados do D0 e da reavaliação nas unidades indicadas e confirme a insuficiência renal."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Louvet A, et al. Hepatology. 2007;45:1348–1354. https://pubmed.ncbi.nlm.nih.gov/17518367/"
      url := "https://pubmed.ncbi.nlm.nih.gov/17518367/"
      version := "Ano(s) explicitado(s) na referência: 2007" },
    { id := "reference-2"
      citation := "Garcia-Saenz-de-Sicilia M, et al. Am J Gastroenterol. 2017;112:306–315. https://pubmed.ncbi.nlm.nih.gov/27922027/"
      url := "https://pubmed.ncbi.nlm.nih.gov/27922027/"
      version := "Ano(s) explicitado(s) na referência: 2017" },
    { id := "reference-3"
      citation := "Jophlin LL, et al. ACG Clinical Guideline: Alcohol-Associated Liver Disease. 2024;119:30–54. https://pmc.ncbi.nlm.nih.gov/articles/PMC11040545/"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC11040545/"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-4"
      citation := "Ministério da Saúde. Portaria GM/MS nº 8.041/2025, republicada em 21/01/2026, art. 129. https://bvsms.saude.gov.br/bvs/saudelegis/gm/2026/prt8041_21_01_2026_rep.html"
      url := "https://bvsms.saude.gov.br/bvs/saudelegis/gm/2026/prt8041_21_01_2026_rep.html"
      version := "Ano(s) explicitado(s) na referência: 2025, 2026" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Lille usa idade, albumina inicial, bilirrubina inicial e sua variação, TP em segundos e insuficiência renal. Albumina é convertida ×10 para g/L e bilirrubina ×17,1 para µmol/L antes da equação logística."
      sources := #[{ sourceId := "reference-1", locator := "Louvet 2007, Materials and Methods, construção do modelo; Tabela 2, nota sobre insuficiência renal; p. 1351, equação com TP" }]
      declarations := #["MedCalc.Calculators.Lille.renalPenaltyThousandths", "MedCalc.Calculators.Lille.calculate"]
      theorems := #["MedCalc.Calculators.Lille.renal_insufficiency_contributes_only_when_present"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: seis coeficientes, intercepto 3,19, variação bilirrubina D0−D7, unidades e transformação exp(−R)/(1+exp(−R)) comparados com a equação da publicação. A insuficiência renal é creatinina >1,3 mg/dL ou clearance <40 mL/min." },
    { id := "domain-2"
      kind := .domain
      statement := "D4 ou D7 precisa ser escolhido explicitamente, contado do início da corticoterapia; o módulo não aceita substituir TP por INR."
      sources := #[{ sourceId := "reference-1", locator := "Louvet 2007, Development of the Lille Model, p. 1351" }, { sourceId := "reference-2", locator := "Garcia-Saenz-de-Sicilia 2017, Methods e Results, LM4 versus LM7" }, { sourceId := "reference-3", locator := "ACG 2024, Table 2, key concept 28" }]
      declarations := #["MedCalc.Calculators.Lille.Day.number", "MedCalc.Calculators.Lille.parseInput", "MedCalc.Calculators.Lille.calculate"]
      theorems := #["MedCalc.Calculators.Lille.accepted_assessment_days"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: a fórmula implementada usa TP em segundos. A derivação utilizou o sétimo dia de corticoide e a validação retrospectiva aplicou o modelo ao quarto dia. A ACG admite ambos os momentos." },
    { id := "classification-3"
      kind := .classification
      statement := "A classificação binária usa Lille ≥0,45 para não resposta; a ACG usa >0,45 na orientação sobre interrupção do corticoide. A categoria é decidida pelo valor bruto antes de arredondar."
      sources := #[{ sourceId := "reference-1", locator := "Louvet 2007, pp. 1352–1353, Validation e Discussion, grupos com Lille <0,45 e ≥0,45" }, { sourceId := "reference-3", locator := "ACG 2024, Table 2, key concept 28" }, { sourceId := "reference-4", locator := "Art. 129, IV, critério de ausência de resposta para inscrição" }]
      declarations := #["MedCalc.Calculators.Lille.nonResponseCutoff", "MedCalc.Calculators.Lille.classify"]
      theorems := #["MedCalc.Calculators.Lille.nonresponse_iff_raw_score_at_or_above_cutoff", "MedCalc.Calculators.Lille.responder_iff_raw_score_does_not_reach_cutoff"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: o corpo do trabalho original inclui 0,45 no grupo de não resposta. A Portaria usa o mesmo limite como um dentre vários critérios. A orientação terapêutica da ACG usa >0,45. A comparação do valor bruto não tem tolerância." }
  ]
  publicDocs := #[
    { toolId := some "modelo-de-risco-de-lille"
      method := "Modelo dinâmico de resposta após iniciar corticoide."
      population := "Adultos com hepatite associada ao álcool grave tratados com corticoide."
      variant := "Lille original D7 ou alternativa D4, com TP em segundos."
      calculation := "R = 3,19 −0,101×idade +0,147×albumina(g/L) +0,0165×[biliD0−biliD4/D7](µmol/L) −0,206×renal −0,0065×biliD0(µmol/L) −0,0096×TP. Lille = 1/(1+exp(R)), calculado de forma numericamente estável."
      thresholds := "<0,45 resposta provável; ≥0,45 não resposta provável. Classifica valor bruto e exibe três casas."
      interpretation := "Reavaliar corticoterapia com hepatologia; o corte terapêutico >0,45 de diretrizes não deve ser confundido com classificação binária ≥0,45."
      limitations := "D7 conta desde início do corticoide. D4 é variante retrospectivamente estudada; não implica autorização automática para transplante."
      inputs := #[
        { label := "Idade e dia de avaliação", unit := "anos; D4 ou D7" },
        { label := "Albumina inicial", unit := "g/dL", notes := some "Convertida para g/L ×10" },
        { label := "Bilirrubina inicial e seguimento", unit := "mg/dL", notes := some "Convertida para µmol/L ×17,1" },
        { label := "TP inicial", unit := "segundos" },
        { label := "Insuficiência renal inicial", unit := "sim/não", notes := some "Confirmar definição do modelo" }
      ]
      sources := #[
        { id := "louvet2007"
          reference := .publicContext "Louvet A, et al. Hepatology. 2007;45:1348–1354." (some "https://onlinelibrary.wiley.com/doi/10.1002/hep.21607")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Texto integral conferido nos trechos da equação de seis variáveis e corte ≥0,45 do corpo do artigo; versão original utiliza bilirrubina no dia 7." },
        { id := "garcia2017"
          reference := .evidence "reference-2" (some "Garcia-Saenz-de-Sicilia M, et al. Am J Gastroenterol. 2017;112:306–315.") none
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "Resumo primário consultado: avaliação retrospectiva do Lille no dia 4 versus dia 7; não rechecadas todas as análises ou critérios de seleção." },
        { id := "snt8041"
          reference := .evidence "reference-4" (some "Ministério da Saúde. Portaria GM/MS 8.041/2025, republicação de 21/01/2026.") none
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidos art.129 (Maddrey ≥32, MELD 3.0 ≥21 e Lille ≥0,45), coleta única, faixas de renovação e ajuste ×2 entre 12 e 18 anos. Não determina elegibilidade individual." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Equação com TP em segundos, D7 original, D4 alternativo e categoria binária conferidos. A recomendação terapêutica da ACG usa um operador diferente no valor exato de 0,45." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let daySchema := Value.obj #[("type", .str "integer"), ("enum", .arr #[Value.ofNat 4, Value.ofNat 7])]
  let scoreSchema := (NumberRange.fromNats 0 1).schema
  { id := calculatorId
    name := "Modelo de Risco de Lille"
    category := "gastro-hepatology"
    description := "Estima resposta ao corticoide na hepatite associada ao álcool grave no D4 ou D7"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Louvet A, et al. Hepatology. 2007;45:1348–1354. https://pubmed.ncbi.nlm.nih.gov/17518367/",
      "Garcia-Saenz-de-Sicilia M, et al. Am J Gastroenterol. 2017;112:306–315. https://pubmed.ncbi.nlm.nih.gov/27922027/",
      "Jophlin LL, et al. ACG Clinical Guideline: Alcohol-Associated Liver Disease. 2024;119:30–54. https://pmc.ncbi.nlm.nih.gov/articles/PMC11040545/",
      "Ministério da Saúde. Portaria GM/MS nº 8.041/2025, republicada em 21/01/2026, art. 129. https://bvsms.saude.gov.br/bvs/saudelegis/gm/2026/prt8041_21_01_2026_rep.html"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true), ("assessmentDay", daySchema), ("albuminGDl", albuminRange.schema),
      ("bilirubinDay0MgDl", bilirubinRange.schema), ("bilirubinFollowUpMgDl", bilirubinRange.schema),
      ("prothrombinTimeSeconds", prothrombinTimeRange.schema), ("hasRenalInsufficiency", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema), ("assessmentDay", daySchema),
      ("responseCategory", Schema.stringEnum #[Response.responder.key, Response.nonResponder.key])] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Lille
