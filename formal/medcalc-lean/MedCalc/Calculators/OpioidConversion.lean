module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.OpioidConversion

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "conversao-de-opioides"
def clinicalVersion : String := "1.2.0"

inductive Opioid where
  | codeine | fentanylTransdermal | hydrocodone | hydromorphone | methadone
  | morphine | oxycodone | oxymorphone | tapentadol | tramadol
  deriving DecidableEq

def opioids : Array Opioid := #[
  .codeine, .fentanylTransdermal, .hydrocodone, .hydromorphone, .methadone,
  .morphine, .oxycodone, .oxymorphone, .tapentadol, .tramadol ]

structure OpioidDetails where
  code : String
  label : String
  factorHundredths : Nat

def Opioid.details : Opioid → OpioidDetails
  | .codeine => ⟨"codeine", "Codeína", 15⟩
  | .fentanylTransdermal => ⟨"fentanylTransdermal", "Fentanil transdérmico", 240⟩
  | .hydrocodone => ⟨"hydrocodone", "Hidrocodona", 100⟩
  | .hydromorphone => ⟨"hydromorphone", "Hidromorfona", 500⟩
  | .methadone => ⟨"methadone", "Metadona", 470⟩
  | .morphine => ⟨"morphine", "Morfina", 100⟩
  | .oxycodone => ⟨"oxycodone", "Oxicodona", 150⟩
  | .oxymorphone => ⟨"oxymorphone", "Oximorfona", 300⟩
  | .tapentadol => ⟨"tapentadol", "Tapentadol", 40⟩
  | .tramadol => ⟨"tramadol", "Tramadol", 20⟩

def Opioid.doseUnit : Opioid → String
  | .fentanylTransdermal => "mcg/h"
  | _ => "mg/dia"

def Opioid.factor (opioid : Opioid) : JsonNum :=
  JsonNum.ofScaled (.ofNat opioid.details.factorHundredths) 2

def dailyDoseRange : NumberRange := ⟨JsonNum.ofScaled 1 2, JsonNum.ofNat 100000⟩

structure Input where
  opioid : Opioid
  dailyDose : JsonNum

def parseInput (json : Value) : Option Input := do
  let code ← json.getStr? "fromOpioid"
  let opioid ← opioids.find? (fun item => item.details.code == code)
  let dailyDose ← dailyDoseRange.read json "dailyDose"
  return { opioid, dailyDose }

def mmePerDay (input : Input) : Float :=
  input.dailyDose.toFloat * input.opioid.factor.toFloat

def reachesGuidepost (mme : Float) : Bool := decide (50 ≤ mme)

def baseWarnings : Array ClinicalWarning := #[
    { level := .caution
      message := "O risco de overdose aumenta progressivamente com a dose e não existe um limiar de MME abaixo do qual o risco seja eliminado." },
    { level := .caution
      message := "Os fatores CDC usam mg/dia para os opioides listados e mcg/h somente para fentanil transdérmico; não aplique automaticamente a vias parenterais, neuraxiais, bucal/nasal ou formulações de depósito." },
    { level := .caution
      message := "O escopo CDC é dor em adultos ≥18 anos no ambulatório; não aplique automaticamente a crianças/adolescentes, dor oncológica, doença falciforme, cuidados paliativos/fim de vida, transtorno por uso de opioides ou buprenorfina." },
    { level := .danger
      message := "MME estima exposição e não deve ser invertido para definir a dose de outro opioide; rotação exige avaliação clínica e redução por tolerância cruzada incompleta." },
    { level := .caution
      message := "Divergência brasileira: protocolos institucionais podem usar equivalências específicas por via e indicação, diferentes dos fatores MME ambulatoriais do CDC. Esta calculadora implementa somente a tabela CDC 2022 e não mistura esses caminhos." } ]

def guidepostWarning : ClinicalWarning :=
  { level := .caution
    message := "Ao considerar iniciar ou elevar a dose total para ≥50 MME/dia, pause e reavalie benefícios e riscos; se mantida, intensifique o seguimento e ofereça naloxona e educação para prevenção de overdose. Não reduza abruptamente uma terapia estável com base apenas neste número." }

def Opioid.warning : Opioid → Option ClinicalWarning
  | .methadone =>
    some { level := .danger
           message := "Tenha cautela particular com metadona: meia-vida e depressão respiratória são variáveis e podem durar mais que a analgesia." }
  | .fentanylTransdermal =>
    some { level := .caution
           message := "Fentanil transdérmico usa mcg/h e a absorção pode ser alterada por calor e outros fatores locais." }
  | .tapentadol | .tramadol =>
    some { level := .caution
           message := "Tapentadol e tramadol têm mecanismos adicionais; o CDC observa incerteza sobre a relação dose-MME e risco de overdose comparada a agonistas mu puros." }
  | _ => none

def warnings (opioid : Opioid) (mme : Float) : Array ClinicalWarning :=
  let warnings := if reachesGuidepost mme then baseWarnings.push guidepostWarning else baseWarnings
  match opioid.warning with
  | none => warnings
  | some warning => warnings.push warning

def tone (mme : Float) : Tone := if reachesGuidepost mme then .warning else .info

def calculate (input : Input) : SimpleClinicalResult :=
  let mme := mmePerDay input
  let display := FloatDecimal.formatCalculatedValue mme 1
  let dose := FloatDecimal.formatInputNumber input.dailyDose
  let regime := s!"{dose} {input.opioid.doseUnit} de {input.opioid.details.label}"
  { title := "MME estimado"
    value := .str display
    unit := some "MME/dia"
    tone := tone mme
    metrics := some #[
      { label := "Regime informado", value := .str regime },
      { label := "Fator CDC", value := .num input.opioid.factor },
      { label := "Exposição estimada", value := .str display, unit := some "MME/dia" } ]
    interpretation :=
      { severity := .none
        summary := s!"{regime} corresponde a {display} MME/dia."
        recommendationLevel := .notApplicable
        recommendations := #["Some a exposição de todas as prescrições opioides do paciente; este resultado representa somente o regime informado."]
        warnings := warnings input.opioid mme }
    extraFields := #[("mmePerDay", .num (FloatDecimal.toJsonNum mme))] }

theorem all_cdc_factors_positive (opioid : Opioid) : 0 < opioid.details.factorHundredths := by
  cases opioid <;> decide

theorem transdermal_fentanyl_only_in_mcg_per_hour (opioid : Opioid) :
    opioid.doseUnit = "mcg/h" ↔ opioid = .fentanylTransdermal := by
  cases opioid <;> decide

theorem guidepost_tone_uses_unformatted_exposure (mme : Float) :
    tone mme = .warning ↔ 50 ≤ mme := by
  by_cases high : 50 ≤ mme <;> simp [tone, reachesGuidepost, high]

theorem caution_count (opioid : Opioid) (mme : Float) :
    (warnings opioid mme).size =
      5 + (if 50 ≤ mme then 1 else 0) + (if opioid.warning.isSome then 1 else 0) := by
  by_cases high : 50 ≤ mme <;> cases special : opioid.warning <;>
    simp [warnings, reachesGuidepost, baseWarnings, high, special]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["positive_cdc_factors", "only_transdermal_fentanyl_in_mcg_per_hour",
      "unformatted_exposure_controls_cdc_50_mme_guidepost", "guidepost_and_drug_warnings_accumulate"]
    unverifiedScope := #[
      "The 2022 CDC table estimates exposure for a single supported opioid regimen in the outpatient pain context for adults. The listed numerical units do not authorize use for other routes including injectable, neuraxial, buccal, intranasal and depot preparations.",
      "The calculator does not support another opioid as a conversion destination, buprenorphine, or treatment of opioid use disorder. Cancer pain, sickle-cell disease, palliative care and end-of-life care require different pathways.",
      "The ≥50 MME/day guidepost applies to the unrounded estimate, is not a ceiling, and does not remove overdose risk at smaller doses. The evaluator computes one regimen and cannot assess combined exposure or individual contraindications.",
      "The calculation uses binary64 multiplication; exact positivity of table weights and the warning rules are proven, not individual pharmacologic equivalence or numerical error." ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe o opioide e uma dose diária positiva."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def opioidSchema : Value :=
  .obj #[("type", .str "string"), ("oneOf", .arr (opioids.map fun opioid =>
    Value.obj #[
      ("const", .str opioid.details.code),
      ("title", .str s!"{opioid.details.label} ({opioid.doseUnit})"),
      ("x-medcalc-display", Value.obj #[("unit", .str opioid.doseUnit)]) ]))]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Dowell D, et al. CDC Clinical Practice Guideline for Prescribing Opioids for Pain — United States, 2022. MMWR 2022;71(3):1-95. DOI: 10.15585/mmwr.rr7103a1. MME table and Recommendations 4, 7, 8."
      url := "https://www.cdc.gov/mmwr/volumes/71/rr/rr7103a1.htm"
      version := "CDC MMWR Recommendations and Reports 2022;71(3), 4 de novembro de 2022" },
    { id := "reference-2"
      citation := "Instituto Nacional de Cardiologia. Analgesia e sedação no pós-operatório de cirurgias cardiopediátricas. PTC.INC.012, Tabela 4. Separate clinical scope."
      url := "https://dspace.inc.saude.gov.br/server/api/core/bitstreams/749a6e22-852b-443e-9cd8-8e66f568840a/content"
      version := "PTC.INC.012, 22 de julho de 2022, Tabela 4" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Exposição em MME/dia é a dose multiplicada pelo fator CDC 2022. Fentanil transdérmico usa mcg/h; os demais itens usam mg/dia. A tabela contém os dez fatores publicados, incluindo metadona 4,7 e hidromorfona 5."
      sources := #[{ sourceId := "reference-1", locator := "TABLE, Morphine milligram equivalent doses; notas 1–3" }]
      declarations := #["MedCalc.Calculators.OpioidConversion.Opioid.details", "MedCalc.Calculators.OpioidConversion.Opioid.factor", "MedCalc.Calculators.OpioidConversion.Opioid.doseUnit", "MedCalc.Calculators.OpioidConversion.mmePerDay"]
      theorems := #["MedCalc.Calculators.OpioidConversion.all_cdc_factors_positive", "MedCalc.Calculators.OpioidConversion.transdermal_fentanyl_only_in_mcg_per_hour"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferidos fatores e unidades da tabela CDC. Essa equivalência de exposição não é uma dose de rotação de opioides." },
    { id := "recommendation-2"
      kind := .recommendation
      statement := "O MME calculado não deve ser invertido para prescrever outro opioide, devido à tolerância cruzada incompleta e à variabilidade individual."
      sources := #[{ sourceId := "reference-1", locator := "TABLE, caution 3" }]
      declarations := #["MedCalc.Calculators.OpioidConversion.baseWarnings", "MedCalc.Calculators.OpioidConversion.warnings", "MedCalc.Calculators.OpioidConversion.calculate"]
      theorems := #[]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Conferida a ressalva explícita do CDC; não se valida um algoritmo de troca ou desmame." },
    { id := "classification-3"
      kind := .classification
      statement := "50 MME/dia é apresentado como ponto de reavaliação contextual, sem faixa rígida em 90; o protocolo brasileiro de cardiopediatria tem outra população e não é misturado aos fatores CDC."
      sources := #[{ sourceId := "reference-1", locator := "Recommendation 4, implementation considerations, before increasing to ≥50 MME/day" }, { sourceId := "reference-2", locator := "PTC.INC.012, pós-operatório de cirurgia cardiopediátrica, tabela 4" }]
      declarations := #["MedCalc.Calculators.OpioidConversion.reachesGuidepost", "MedCalc.Calculators.OpioidConversion.guidepostWarning", "MedCalc.Calculators.OpioidConversion.tone"]
      theorems := #["MedCalc.Calculators.OpioidConversion.guidepost_tone_uses_unformatted_exposure", "MedCalc.Calculators.OpioidConversion.caution_count"]
      support := .sourceVerified
      notes := "O CDC orienta reavaliar riscos e benefícios antes de elevar a exposição para ≥50 MME/dia. O protocolo pediátrico descreve analgesia e sedação no pós-operatório e não é fonte da tabela CDC." }
  ]
  publicDocs := #[
    { toolId := some "conversao-de-opioides"
      method := "Estimativa de exposição diária em equivalentes de morfina (MME/dia) pela tabela CDC 2022 para um único regime opioide informado."
      population := "Escopo da fonte CDC: adultos em cuidado ambulatorial por dor aguda/subaguda/crônica; não foi desenhado para dor oncológica, falciforme, cuidados paliativos/fim de vida, OUD ou pediatria."
      variant := "Tabela CDC 2022 de MME para dor ambulatorial; apenas exposição, sem target-opioid conversion."
      calculation := "MME/dia = dose informada × fator CDC. Fatores implementados: codeína 0,15; fentanil TD 2,4; hidrocodona 1; hidromorfona 5; metadona 4,7; morfina 1; oxicodona 1,5; oximorfona 3; tapentadol 0,4; tramadol 0,2."
      thresholds := "≥50 MME/dia gera apenas o guidepost CDC de reavaliar benefícios/riscos e intensificar precauções; não existe cutoff de risco zero nem um degrau rígido de 90 MME no runtime."
      interpretation := "Quantifica exposição relativa do regime informado. Para exposição total é preciso somar todos os opioides. MME nunca deve ser invertido para prescrever a dose de outro opioide."
      limitations := "Equivalência varia por via, formulação, indicação e pessoa. Metadona e fentanil exigem cautela adicional; tapentadol/tramadol têm mecanismos adicionais. Rotação exige redução por tolerância cruzada incompleta e julgamento clínico."
      inputs := #[
        { label := "Opioide", unit := "fármaco/formulação da tabela" },
        { label := "Dose diária", unit := "mg/dia, exceto fentanil transdérmico em mcg/h" }
      ]
      sources := #[
        { id := "cdcMme2022"
          reference := .evidence "reference-1" (some "CDC. Clinical Practice Guideline for Prescribing Opioids for Pain — United States, 2022.") none
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Tabela oficial conferida: fatores codeína 0,15; fentanil transdérmico 2,4 mcg/h; hidrocodona 1; hidromorfona 5; metadona 4,7; morfina 1; oxicodona 1,5; oximorfona 3; tapentadol 0,4; tramadol 0,2. CDC alerta contra inverter MME para dose de rotação." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Todos os fatores e unidades do runtime correspondem à tabela CDC 2022 selecionada e o produto preserva o aviso explícito de não inverter MME." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Conversão de opioides"
    category := "pharmacology-dosing-conversions"
    description := "Estimativa de exposição em MME/dia para opioides comuns, sem conversão de dose para rotação"
    clinicalVersion
    references := #[
      "Dowell D, et al. CDC Clinical Practice Guideline for Prescribing Opioids for Pain — United States, 2022. MMWR 2022;71(3):1-95. DOI: 10.15585/mmwr.rr7103a1. MME table and Recommendations 4, 7, 8.",
      "Instituto Nacional de Cardiologia. Analgesia e sedação no pós-operatório de cirurgias cardiopediátricas. PTC.INC.012, Tabela 4. Separate clinical scope."
    ]
    verification
    inputSchemaJson := Schema.object #[("fromOpioid", opioidSchema), ("dailyDose", dailyDoseRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("mmePerDay", .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]) ] Schema.string
    evaluate := evaluateJson }

end MedCalc.Calculators.OpioidConversion
