module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.EuroscoreIi

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "euroscore-ii-european-system-for-cardiac-operative-risk-evaluation"
def clinicalVersion := "1.1.0"

private def ageRange := NumberRange.fromNats 18 95

structure RiskChoice (α : Type) where
  key : α
  breakdownLabel : String
  optionLabel : String
  coefficientTenMillionths : Nat := 0

def findChoice [BEq α] (choices : Array (RiskChoice α)) (key : α) : Option (RiskChoice α) :=
  choices.find? (fun choice => choice.key == key)

private def coefficient (scaled : Nat) : Float := (JsonNum.ofScaled (Int.ofNat scaled) 7).toFloat

private def choiceSchema (choices : Array (RiskChoice α)) (encode : α → Value) (type : String)
    (showCoefficient : Bool := true) : Value :=
  .obj #[("type", .str type), ("oneOf", .arr (choices.map fun choice =>
    let title := if showCoefficient && choice.coefficientTenMillionths != 0 then
      let amount := formatInputNumber (JsonNum.ofScaled (Int.ofNat choice.coefficientTenMillionths) 7)
      s!"{choice.optionLabel} (+{amount})"
      else choice.optionLabel
    Value.obj #[("const", encode choice.key), ("title", .str title)]))]

private def sexChoices : Array (RiskChoice String) := #[
  ⟨"male", "não", "Masculino", 0⟩, ⟨"female", "sim", "Feminino", 2196434⟩]

private def nyhaChoices : Array (RiskChoice Nat) := #[
  ⟨1, "Classe I", "I", 0⟩, ⟨2, "Classe II", "II", 1070545⟩,
  ⟨3, "Classe III", "III", 2958358⟩, ⟨4, "Classe IV", "IV", 5597929⟩]

def renalChoices : Array (RiskChoice String) := #[
  ⟨"normal", "Normal (>85 mL/min)", "Normal: ClCr >85 mL/min", 0⟩,
  ⟨"moderate", "Moderada (50-85 mL/min)", "Moderada: ClCr 50-85", 3035530⟩,
  ⟨"severe", "Grave (<50 mL/min)", "Grave: ClCr <50", 8592256⟩,
  ⟨"dialysis", "Diálise", "Diálise", 6421508⟩]

private def lvChoices : Array (RiskChoice String) := #[
  ⟨"good", "Boa (FEVE >50%)", "Boa: FEVE >50%", 0⟩,
  ⟨"moderate", "Moderada (FEVE 31-50%)", "Moderada: FEVE 31-50%", 3150652⟩,
  ⟨"poor", "Ruim (FEVE 21-30%)", "Ruim: FEVE 21-30%", 8084096⟩,
  ⟨"very-poor", "Muito ruim (FEVE <=20%)", "Muito ruim: FEVE <=20%", 9346919⟩]

private def pulmonaryChoices : Array (RiskChoice String) := #[
  ⟨"normal", "Sem hipertensão (PASP <31 mmHg)", "Sem hipertensão: PASP <31 mmHg", 0⟩,
  ⟨"moderate", "Moderada (PASP 31-55 mmHg)", "Moderada: PASP 31-55 mmHg", 1788899⟩,
  ⟨"severe", "Grave (PASP >55 mmHg)", "Grave: PASP >55 mmHg", 3491475⟩]

private def urgencyChoices : Array (RiskChoice String) := #[
  ⟨"elective", "Eletiva", "Eletiva", 0⟩, ⟨"urgent", "Urgente", "Urgente", 3174673⟩,
  ⟨"emergency", "Emergência", "Emergência", 7039121⟩, ⟨"salvage", "Salvamento", "Salvamento", 13629470⟩]

private def procedureChoices : Array (RiskChoice String) := #[
  ⟨"isolated-cabg", "CRM isolada", "CRM isolada", 0⟩,
  ⟨"single-non-cabg", "Procedimento único não CRM", "Procedimento único não CRM", 62118⟩,
  ⟨"two-procedures", "Dois procedimentos", "Dois procedimentos", 5521478⟩,
  ⟨"three-or-more", "Três ou mais procedimentos", "Três ou mais procedimentos", 9724533⟩]

theorem renal_coefficients_distinguish_dialysis_and_severe_impairment :
    (findChoice renalChoices "normal").map RiskChoice.coefficientTenMillionths = some 0 ∧
    (findChoice renalChoices "moderate").map RiskChoice.coefficientTenMillionths = some 3035530 ∧
    (findChoice renalChoices "severe").map RiskChoice.coefficientTenMillionths = some 8592256 ∧
    (findChoice renalChoices "dialysis").map RiskChoice.coefficientTenMillionths = some 6421508 := by decide

structure Input where
  ageYears : Nat
  sex : RiskChoice String
  nyha : RiskChoice Nat
  ccsClass4 : Bool
  insulinDiabetes : Bool
  extracardiacArteriopathy : Bool
  chronicPulmonaryDisease : Bool
  poorMobility : Bool
  previousCardiacSurgery : Bool
  renal : RiskChoice String
  activeEndocarditis : Bool
  criticalPreoperativeState : Bool
  lv : RiskChoice String
  recentMi : Bool
  pulmonaryPressure : RiskChoice String
  urgency : RiskChoice String
  procedure : RiskChoice String
  thoracicAortaSurgery : Bool

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let sex ← (json.getStr? "sex").bind (findChoice sexChoices)
  let nyhaIndex ← (json.getNum? "nyhaClass").bind JsonNum.toInt?
  let nyha ← findChoice nyhaChoices nyhaIndex.toNat
  let ccs ← json.getBool? "hasCcsClass4Angina"
  let diabetes ← json.getBool? "hasInsulinDiabetes"
  let extracardiac ← json.getBool? "hasExtracardiacArteriopathy"
  let lungDisease ← json.getBool? "hasChronicPulmonaryDisease"
  let mobility ← json.getBool? "hasPoorMobility"
  let previous ← json.getBool? "hasPreviousCardiacSurgery"
  let renal ← (json.getStr? "renalFunction").bind (findChoice renalChoices)
  let endocarditis ← json.getBool? "hasActiveEndocarditis"
  let critical ← json.getBool? "hasCriticalPreoperativeState"
  let lv ← (json.getStr? "lvFunction").bind (findChoice lvChoices)
  let recentMi ← json.getBool? "hasRecentMi"
  let pulmonary ← (json.getStr? "pulmonaryPressure").bind (findChoice pulmonaryChoices)
  let urgency ← (json.getStr? "urgency").bind (findChoice urgencyChoices)
  let procedure ← (json.getStr? "procedureWeight").bind (findChoice procedureChoices)
  let aorta ← json.getBool? "hasThoracicAortaSurgery"
  return ⟨age.toNat, sex, nyha, ccs, diabetes, extracardiac, lungDisease, mobility, previous, renal,
    endocarditis, critical, lv, recentMi, pulmonary, urgency, procedure, aorta⟩

theorem rejects_invalid_age (json : Value)
    (invalid : (NumberRange.fromNats 18 95).read json "ageYears" = none) :
    parseInput json = none := by
  change ageRange.read json "ageYears" = none at invalid
  simp [parseInput, invalid]

def ageVariable (age : Nat) : Nat := if age ≤ 60 then 1 else age - 59

theorem age_variable_is_one_through_60 (age : Nat) (young : age ≤ 60) : ageVariable age = 1 := by
  simp [ageVariable, young]

theorem age_variable_rises_each_year_after_60 (age : Nat) (older : 60 ≤ age) :
    ageVariable (age + 1) = ageVariable age + 1 := by
  unfold ageVariable
  split <;> split <;> omega

private structure Contribution where
  label : String
  value : DisplayValue
  weight : Float

private def chosen (label : String) (choice : RiskChoice α) : Contribution :=
  ⟨label, .str choice.breakdownLabel, coefficient choice.coefficientTenMillionths⟩

private def binary (label : String) (present : Bool) (scaled : Nat) : Contribution :=
  ⟨label, .str (if present then "sim" else "não"), if present then coefficient scaled else 0⟩

private def contributions (input : Input) : Array Contribution :=
  let age := ageVariable input.ageYears
  #[
    ⟨"Idade transformada", .num (JsonNum.ofNat age), coefficient 285181 * Float.ofNat age⟩,
    chosen "Sexo feminino" input.sex,
    chosen "NYHA" input.nyha,
    binary "CCS classe IV" input.ccsClass4 2226147,
    binary "Diabetes em uso de insulina" input.insulinDiabetes 3542749,
    binary "Arteriopatia extracardíaca" input.extracardiacArteriopathy 5360268,
    binary "Doença pulmonar crônica" input.chronicPulmonaryDisease 1886564,
    binary "Mobilidade limitada" input.poorMobility 2407181,
    binary "Cirurgia cardíaca prévia" input.previousCardiacSurgery 11185990,
    chosen "Função renal" input.renal,
    binary "Endocardite ativa" input.activeEndocarditis 6194522,
    binary "Estado pré-operatório crítico" input.criticalPreoperativeState 10865170,
    chosen "Função ventricular esquerda" input.lv,
    binary "IAM recente" input.recentMi 1528943,
    chosen "Pressão pulmonar" input.pulmonaryPressure,
    chosen "Urgência" input.urgency,
    chosen "Peso do procedimento" input.procedure,
    binary "Cirurgia de aorta torácica" input.thoracicAortaSurgery 6527205
  ]

def interpretation (percent : JsonNum) : ClinicalInterpretation :=
  { severity := .none
    summary := s!"EuroSCORE II: mortalidade hospitalar estimada {formatInputNumber percent}%."
    recommendationLevel := .notApplicable
    recommendations := #[
      "Use para estimativa de risco operatório em cirurgia cardíaca aberta adulta junto com avaliação cirúrgica e fatores não capturados pelo modelo."
    ]
    warnings := #[
      { level := .caution
        message := "O desfecho primário original é mortalidade hospitalar na base hospitalar após cirurgia cardíaca adulta (mortalidade em 30 e 90 dias foi secundária). Use as definições originais das variáveis: a estimativa é para grupos semelhantes, não para o indivíduo; confirme a calibração local, especialmente em populações brasileiras." },
      { level := .caution
        message := "Não aplique em cirurgia não cardíaca nem em procedimentos transcateter, como TAVI, que não foram validados no conjunto original." }
    ] }

theorem continuous_probability_does_not_assign_risk_bands (percent : JsonNum) :
    (interpretation percent).severity = .none ∧ (interpretation percent).recommendationLevel = .notApplicable := by
  simp [interpretation]

def calculate (input : Input) : SimpleClinicalResult :=
  let terms := contributions input
  let logit := terms.foldl (fun sum item => sum + item.weight) (-5.324537 : Float)
  let odds := logit.exp
  let percent := floatRoundedToJsonNum ((odds / (1 + odds)) * 100) 2
  let roundedLogit := floatRoundedToJsonNum logit 3
  { title := "EuroSCORE II"
    value := .num percent
    unit := some "%"
    tone := .info
    metrics := some #[{ label := "Preditor linear", value := .num roundedLogit }]
    breakdown := some (terms.map fun item => {
      label := item.label
      value := item.value
      points := some (floatRoundedToJsonNum item.weight 3) })
    interpretation := interpretation percent
    extraFields := #[("mortalityPercent", .num percent), ("linearPredictor", .num roundedLogit)] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "age_term_is_one_through_age_60", "age_term_increases_per_year_thereafter",
      "source_renal_coefficients_distinguish_dialysis_and_severe_impairment", "no_fabricated_risk_band"
    ]
    unverifiedScope := #[
      "The Nashef et al. narrative defines 50–85 mL/min for moderate and <50 for severe impairment. Table 6 prints overlapping 50–85 and ≤50 labels, and the appendix prints 51–85 and ≤50. This implementation follows the narrative. The caller supplies the applicable category and considers dialysis separately.",
      "The original target is in-hospital mortality in adult open cardiac surgery, with age range 18–95. Noncardiac and transcatheter use was not validated. Local calibration, especially in the Brazilian population, can differ.",
      "Binary64 accumulation, exponential, percentage and display rounding are checked empirically. The original model does not define universal categories or an intervention threshold."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe variáveis válidas para o EuroSCORE II."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Nashef SAM, et al. EuroSCORE II. Eur J Cardiothorac Surg. 2012;41:734–745, Table 6. https://doi.org/10.1093/ejcts/ezs043"
        url := "https://www.euroscore.org/index.php?fid=201"
        version := "Nashef et al., 2012, Tabela 6" },
      { id := "reference-2"
        citation := "Royal Papworth Hospital. EuroSCORE II calculator and operational definitions. https://www.euroscore.org/index.php?id=17&lang=en"
        url := "https://www.euroscore.org/index.php?id=17&lang=en"
        version := "Royal Papworth Hospital, calculadora EuroSCORE II, versão consultada em 21/11/2026" },
      { id := "reference-3"
        citation := "Mejia OAV, et al. Brazilian cardiac surgery model validation. PLoS One. 2020;15:e0238737. https://doi.org/10.1371/journal.pone.0238737"
        url := "https://doi.org/10.1371/journal.pone.0238737"
        version := "2020" },
      { id := "reference-4"
        citation := "Wolf PJW, Amato VL. Performance in isolated CABG in São Paulo. Braz J Cardiovasc Surg. 2024;39:e20230282. https://doi.org/10.21470/1678-9741-2023-0282"
        url := "https://doi.org/10.21470/1678-9741-2023-0282"
        version := "2024" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "EuroSCORE II aplica regressão logística com intercepto −5,324537 e coeficientes publicados; idade é 1 até 60 e idade−59 acima de 60."
        sources := #[{ sourceId := "reference-1", locator := "Nashef et al., Calculating the risk, transformação etária; Tabela 6, coeficientes e constante" }]
        declarations := #["MedCalc.Calculators.EuroscoreIi.ageVariable", "MedCalc.Calculators.EuroscoreIi.calculate"]
        theorems := #["MedCalc.Calculators.EuroscoreIi.renal_coefficients_distinguish_dialysis_and_severe_impairment", "MedCalc.Calculators.EuroscoreIi.age_variable_is_one_through_60", "MedCalc.Calculators.EuroscoreIi.age_variable_rises_each_year_after_60"]
        support := .sourceVerified
        notes := "Os 29 coeficientes e o intercepto −5,324537 foram comparados à Tabela 6, inclusive 0,0062118 para um procedimento que não seja CABG isolada. O texto codifica idade ≤60 como 1, 61 como 2 e assim por diante." },
      { id := "domain-1"
        kind := .domain
        statement := "Modelo prevê mortalidade hospitalar em cirurgia cardíaca aberta de adultos, com idade aceita até 95; mantém a variante de clearance renal e pressão pulmonar da calculadora oficial."
        sources := #[{ sourceId := "reference-1", locator := "Nashef et al., Primary outcome e Table 6, regressão em pacientes submetidos a cirurgia cardíaca" }, { sourceId := "reference-2", locator := "Calculadora oficial, seleção de idade, renal impairment e pulmonary hypertension" }]
        declarations := #["MedCalc.Calculators.EuroscoreIi.renalChoices", "MedCalc.Calculators.EuroscoreIi.parseInput", "MedCalc.Calculators.EuroscoreIi.calculate"]
        theorems := #["MedCalc.Calculators.EuroscoreIi.rejects_invalid_age"]
        support := .sourceVerified
        notes := "A calculadora oficial atribui 50 mL/min ao grupo 50–85 e 55 mmHg ao grupo 31–55. Esses limites resolvem sobreposições da Tabela 6. A entrada aceita a população adulta até o limite divulgado do cálculo. A prova liga a faixa de idade à recusa de entradas pelo avaliador." },
      { id := "classification-1"
        kind := .classification
        statement := "O resultado apresenta probabilidade contínua, sem inventar faixas baixo/moderado/alto; arredondamento é apenas de exibição."
        sources := #[]
        declarations := #["MedCalc.Calculators.EuroscoreIi.interpretation", "MedCalc.Calculators.EuroscoreIi.calculate"]
        theorems := #["MedCalc.Calculators.EuroscoreIi.continuous_probability_does_not_assign_risk_bands"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente." }
    ]
    publicDocs := #[
      { toolId := some "euroscore-ii-european-system-for-cardiac-operative-risk-evaluation"
        method := "Modelo logístico EuroSCORE II para mortalidade hospitalar após cirurgia cardíaca aberta em adultos."
        population := "Adultos 18–95 anos em cirurgia cardíaca aberta; não é modelo de cirurgia não cardíaca ou transcateter."
        variant := "EuroSCORE II 2012, coeficientes originais e categorias operacionais Royal Papworth; ClCr=50 moderada."
        calculation := "Preditor linear com intercepto −5,324537 e coeficientes publicados; idade Xi=1 até 60, depois idade−59. Probabilidade = exp(LP)/(1+exp(LP)) ×100, exibida com duas casas."
        thresholds := "É probabilidade contínua sem bandas validadas. Função renal: normal >85, moderada 50–85, grave <50, diálise separada. Exatamente 50 é moderada no runtime."
        interpretation := "Mortalidade hospitalar estimada, a ser calibrada/interpretada com centro, procedimento e julgamento cirúrgico."
        limitations := "Publicação contém conflito interno em renal (tabela/texto 50–85/<50 versus apêndice 51–85/≤50). Runtime segue tabela/texto e calculadora oficial. Não validado >95 anos."
        inputs := #[
          { label := "Idade/sexo", unit := "anos/categoria" },
          { label := "NYHA/CCS/DM insulinizado e comorbidades", unit := "categorias/Sim-Não" },
          { label := "Função renal", unit := "ClCr/dialise categoria" },
          { label := "Endocardite/estado crítico/FEVE/IAM/PASP", unit := "categorias" },
          { label := "Urgência/peso do procedimento/aorta torácica", unit := "categorias" }
        ]
        sources := #[
          { id := "euroscore2012"
            reference := .evidence "reference-1" (some "Nashef SAM, et al. EuroSCORE II. Eur J Cardiothorac Surg. 2012;41:734–745.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Coeficientes logísticos, transformação etária, categorias renais e demais variáveis do modelo conferidos diretamente no artigo." },
          { id := "euroscoreOfficial"
            reference := .evidence "reference-2" (some "Royal Papworth Hospital. EuroSCORE II calculator.") none
            role := "context"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Calculadora/tabela oficial conferida para categorias operacionais, inclusive renal e coeficientes publicados." }
        ]
        correspondence :=
          { status := "divergence"
            summary := "Modelo e coeficientes correspondem; fronteira renal exatamente 50 segue tabela/texto/calculadora oficial, mas diverge de um apêndice do próprio artigo." }
        discrepancies := #[
          { claim := "O artigo EuroSCORE II é internamente consistente para ClCr=50."
            observed := "Runtime/official/table: 50–85 moderada, <50 grave; apêndice posterior apresenta 51–85 e ≤50."
            sources := #["euroscore2012", "euroscoreOfficial"]
            nature := "Conflito interno de fronteira renal."
            humanDecision := "Manter paridade com a calculadora oficial ou adotar outra definição somente após decisão clínica formal." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  let percent := (NumberRange.fromNats 0 100).schema
  let stringChoices := fun choices => choiceSchema choices Value.str "string"
  { id := calculatorId
    name := "EuroSCORE II"
    category := "perioperative-anesthesia"
    description := "Estima mortalidade hospitalar após cirurgia cardíaca aberta adulta pelo EuroSCORE II"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Nashef SAM, et al. EuroSCORE II. Eur J Cardiothorac Surg. 2012;41:734–745, Table 6. https://doi.org/10.1093/ejcts/ezs043",
      "Royal Papworth Hospital. EuroSCORE II calculator and operational definitions. https://www.euroscore.org/index.php?id=17&lang=en",
      "Mejia OAV, et al. Brazilian cardiac surgery model validation. PLoS One. 2020;15:e0238737. https://doi.org/10.1371/journal.pone.0238737",
      "Wolf PJW, Amato VL. Performance in isolated CABG in São Paulo. Braz J Cardiovasc Surg. 2024;39:e20230282. https://doi.org/10.21470/1678-9741-2023-0282"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true), ("sex", stringChoices sexChoices),
      ("nyhaClass", choiceSchema nyhaChoices Value.ofNat "integer" false), ("hasCcsClass4Angina", Schema.boolean),
      ("hasInsulinDiabetes", Schema.boolean), ("hasExtracardiacArteriopathy", Schema.boolean),
      ("hasChronicPulmonaryDisease", Schema.boolean), ("hasPoorMobility", Schema.boolean),
      ("hasPreviousCardiacSurgery", Schema.boolean), ("renalFunction", stringChoices renalChoices),
      ("hasActiveEndocarditis", Schema.boolean), ("hasCriticalPreoperativeState", Schema.boolean),
      ("lvFunction", stringChoices lvChoices), ("hasRecentMi", Schema.boolean),
      ("pulmonaryPressure", stringChoices pulmonaryChoices), ("urgency", stringChoices urgencyChoices),
      ("procedureWeight", stringChoices procedureChoices), ("hasThoracicAortaSurgery", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[("mortalityPercent", percent), ("linearPredictor", Schema.number)] percent
    evaluate := evaluateJson }

end MedCalc.Calculators.EuroscoreIi
