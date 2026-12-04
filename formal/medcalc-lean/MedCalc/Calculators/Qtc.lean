module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Qtc

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "qtc"
def clinicalVersion := "1.1.0"

private def ageRange := NumberRange.fromNats 18 120
private def qtRange := NumberRange.fromNats 100 800
private def qrsRange := NumberRange.fromNats 40 300
private def heartRateRange := NumberRange.fromNats 20 250
private def rrRange := NumberRange.fromNats 240 3000

inductive RateSource where
  | heartRate (bpm : JsonNum)
  | rrInterval (milliseconds : JsonNum)

structure Input where
  qtMs : JsonNum
  qrsDurationMs : JsonNum
  regularUnpaced : Bool
  female : Bool
  rate : RateSource

def parseRate (input : Value) : Option RateSource :=
  match input.getField? "heartRate", input.getField? "rrMs" with
  | some _, none => (heartRateRange.read input "heartRate").map RateSource.heartRate
  | none, some _ => (rrRange.read input "rrMs").map RateSource.rrInterval
  | _, _ => none

def parseInput (input : Value) : Option Input := do
  let _ ← (ageRange.read input "ageYears").bind JsonNum.toInt?
  let qt ← qtRange.read input "qtMs"
  let qrs ← qrsRange.read input "qrsDurationMs"
  let regular ← match input.getStr? "rhythmContext" with
    | some "regular-unpaced" => some true
    | some "irregular-or-ventricular-paced" => some false
    | _ => none
  let female ← match input.getStr? "sex" with
    | some "female" => some true
    | some "male" => some false
    | _ => none
  let rate ← parseRate input
  return ⟨qt, qrs, regular, female, rate⟩

def RateSource.values : RateSource → Float × Float
  | .heartRate bpm => (60 / bpm.toFloat, bpm.toFloat)
  | .rrInterval milliseconds =>
    let rr := milliseconds.toFloat / 1000
    (rr, 60 / rr)

def useBazett (bpm : Float) : Bool := decide (60 ≤ bpm ∧ bpm ≤ 90)

def brazilianUpperLimit (female : Bool) : Nat := if female then 470 else 450
def ahaUpperLimit (female : Bool) : Nat := if female then 480 else 470

inductive Category where
  | short | atOrBelowUpperLimit | aboveUpperLimit | marked
  deriving DecidableEq

def classify (raw : Float) (upper : Nat) : Category :=
  if raw < 340 then .short else if raw ≥ 500 then .marked
  else if raw > Float.ofNat upper then .aboveUpperLimit else .atOrBelowUpperLimit

def Category.code : Category → String
  | .short => "short"
  | .atOrBelowUpperLimit => "at-or-below-brazilian-upper-limit"
  | .aboveUpperLimit => "above-brazilian-upper-limit"
  | .marked => "marked-prolongation"

structure Corrected where
  rrSeconds : Float
  heartRate : Float
  bazett : Float
  fridericia : Float
  framingham : Float
  hodges : Float

def corrected (input : Input) : Corrected :=
  let (rr, rate) := input.rate.values
  let qt := input.qtMs.toFloat
  ⟨rr, rate, qt / rr.sqrt, qt / rr.cbrt, qt + 154 * (1 - rr), qt + 1.75 * (rate - 60)⟩

def Corrected.primary (result : Corrected) : Float :=
  if useBazett result.heartRate then result.bazett else result.framingham

def interpret (category : Category) (bazett : Bool) (primary : JsonNum) (brazilianUpper ahaUpper : Nat) :
    ClinicalInterpretation :=
  let formula := if bazett then "Bazett" else "Framingham"
  let (severity, status, level, recommendation) : Severity × String × RecommendationLevel × String :=
    match category with
    | .short => (.moderate, "abaixo de 340 ms", .consider,
        "QTc <340 ms atende ao critério eletrocardiográfico de QT curto da SBC; confirme a medida e avalie o contexto clínico e familiar.")
    | .marked => (.high, "prolongamento marcado", .recommend,
        "QTc >=500 ms aumenta a preocupação com torsades; confirme a medida e revise fármacos, eletrólitos e monitorização conforme o contexto.")
    | .aboveUpperLimit => (.moderate, "acima do limite superior adotado pela SBC", .consider,
        s!"QTc acima do máximo aceito como normal pela SBC ({brazilianUpper} ms); confirme a medida e revise causas adquiridas e contexto clínico.")
    | .atOrBelowUpperLimit => (.low, "no ou abaixo do limite superior adotado pela SBC", .none,
        s!"Resultado no ou abaixo do limite superior da SBC ({brazilianUpper} ms), sem excluir risco clínico, efeito de fármacos ou síndrome de QT longo.")
  { severity
    summary := s!"QTc por {formula} {primary.toString} ms: {status}."
    recommendationLevel := level
    recommendations := #[recommendation]
    warnings := #[
      { level := .info
        message := if bazett then
          "A SBC 2022 usa Bazett habitualmente; este resultado principal aplica Bazett porque a frequência está entre 60 e 90 bpm."
        else "A SBC 2022 orienta fórmulas lineares fora de 60–90 bpm; este resultado principal usa Framingham e mantém Hodges visível para comparação." },
      { level := .caution
        message := s!"Divergência material: a SBC 2022 aceita até 450 ms em homens e 470 ms em mulheres; a AHA/ACCF usa o percentil 99 de 470/480 ms. A categoria principal segue a SBC; o limite AHA/ACCF deste paciente é {ahaUpper} ms." },
      { level := .caution
        message := "Confirme a medida manual quando a decisão for crítica. Um QTc isolado não diagnostica síndrome de QT longo nem torsades, e avaliações seriadas devem manter derivação, método e fórmula." }
    ] }

def calculate (input : Input) : Value :=
  let result := corrected input
  let bazett := useBazett result.heartRate
  let primary := result.primary
  let brazilianUpper := brazilianUpperLimit input.female
  let ahaUpper := ahaUpperLimit input.female
  let category := classify primary brazilianUpper
  let shown := floatRoundedToJsonNum primary 1
  .obj #[
    ("rrSeconds", .num (floatRoundedToJsonNum result.rrSeconds 3)),
    ("heartRate", .num (floatRoundedToJsonNum result.heartRate 1)),
    ("formulas", .obj #[
      ("bazett", .num (floatRoundedToJsonNum result.bazett 1)),
      ("fridericia", .num (floatRoundedToJsonNum result.fridericia 1)),
      ("framingham", .num (floatRoundedToJsonNum result.framingham 1)),
      ("hodges", .num (floatRoundedToJsonNum result.hodges 1))
    ]),
    ("primaryFormula", .str (if bazett then "bazett" else "framingham")),
    ("correctionStrategy", .str (if bazett then "bazett-standard-rate" else "framingham-linear-outside-standard-rate")),
    ("primaryQtc", .num shown),
    ("primaryQtcBeforeDisplayRounding", .num (floatRoundedToJsonNum primary 4)),
    ("brazilianUpperLimitMs", Value.ofNat brazilianUpper), ("ahaUpperLimitMs", Value.ofNat ahaUpper),
    ("category", .str category.code),
    ("interpretation", (interpret category bazett shown brazilianUpper ahaUpper).toJson)
  ]

theorem requires_one_rate (input : Value) (hr rr : Value) (h : input.getField? "heartRate" = some hr)
    (r : input.getField? "rrMs" = some rr) : (parseRate input).isNone = true := by
  simp [parseRate, h, r]

theorem bazett_rate_interval (rate : Float) : useBazett rate = true ↔ 60 ≤ rate ∧ rate ≤ 90 := by
  simp [useBazett]

theorem source_sex_specific_upper_limits :
    brazilianUpperLimit false = 450 ∧ brazilianUpperLimit true = 470 ∧
    ahaUpperLimit false = 470 ∧ ahaUpperLimit true = 480 := by decide

theorem cutoffs_apply_to_unrounded_qtc (raw : Float) (upper : Nat) :
    (classify raw upper = .short ↔ raw < 340) ∧
    (classify raw upper = .marked ↔ ¬ raw < 340 ∧ 500 ≤ raw) ∧
    (classify raw upper = .aboveUpperLimit ↔ ¬ raw < 340 ∧ ¬ 500 ≤ raw ∧ Float.ofNat upper < raw) := by
  by_cases short : raw < 340 <;> by_cases marked : 500 ≤ raw <;> by_cases prolonged : Float.ofNat upper < raw <;>
    simp [classify, short, marked, prolonged]

def applicabilityReason (input : Input) : Option String :=
  if (ExactRat.ofJsonNum input.qrsDurationMs).ge (ExactRat.ofNat 120) then some
    "Esta interpretação não se aplica a QRS ≥120 ms; considere JT/JTc ou ajuste validado para condução ampla."
  else if !input.regularUnpaced then some
    "Ritmo irregular ou estimulação ventricular exige medição e método específicos; não use este resultado QTc simplificado."
  else none

theorem simplified_qtc_requires_narrow_qrs_and_regular_unpaced_rhythm (input : Input) :
    (applicabilityReason input = none ↔
      ¬ (ExactRat.ofNat 120).leProp (ExactRat.ofJsonNum input.qrsDurationMs) ∧ input.regularUnpaced = true) := by
  by_cases wide : (ExactRat.ofNat 120).leProp (ExactRat.ofJsonNum input.qrsDurationMs) <;>
    cases h : input.regularUnpaced <;> simp [applicabilityReason, ExactRat.ge, ExactRat.le_iff_leProp, wide, h]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "both_rate_sources_are_rejected", "sbc_bazett_within_60_to_90_bpm",
      "source_sex_specific_upper_limits", "cutoffs_apply_to_unrounded_result",
      "simplified_qtc_requires_narrow_qrs_and_regular_unpaced_rhythm"
    ]
    unverifiedScope := #[
      "SBC supplies the normal limits and recommends linear correction outside 60–90 bpm. The app uses Framingham as its primary linear formula and includes 500 ms in the marked category.",
      "QT measurement, rhythm and clinical context are caller assessments. Error bounds for binary64 square and cube roots are not formally established."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Entrada inválida para QTc."
  | some data =>
    match applicabilityReason data with
    | some reason => errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE" reason
    | none => okEnvelope calculatorId clinicalVersion verification (calculate data)

private def inputSchema : Value :=
  let base := Schema.object #[
    ("ageYears", ageRange.schema true), ("qtMs", qtRange.schema), ("qrsDurationMs", qrsRange.schema),
    ("rhythmContext", Schema.stringEnum #["regular-unpaced", "irregular-or-ventricular-paced"]),
    ("sex", Schema.stringEnum #["male", "female"])
  ] #[("heartRate", heartRateRange.schema), ("rrMs", rrRange.schema)]
  match base with
  | .obj fields => .obj (fields.push ("oneOf", .arr #[
      Schema.object #[("heartRate", .bool true)],
      Schema.object #[("rrMs", .bool true)]
    ]))
  | _ => base

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "four-formulas"
        citation := "Vandenberk B, et al. Which QT Correction Formulae to Use for QT Monitoring? J Am Heart Assoc. 2016;5:e003264."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC4937268/"
        version := "Vandenberk et al., 2016" },
      { id := "ref-1"
        citation := "SBC. Diretrizes sobre Análise e Emissão de Laudos Eletrocardiográficos, 2022. DOI: 10.36660/abc.20220623."
        url := "https://doi.org/10.36660/abc.20220623"
        version := "2022" },
      { id := "ref-2"
        citation := "Drew BJ, et al. Prevention of torsade de pointes in hospital settings. Circulation. 2010;121:1047–1060. DOI: 10.1161/CIRCULATIONAHA.109.192704."
        url := "https://doi.org/10.1161/CIRCULATIONAHA.109.192704"
        version := "2010" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: QT corrigido (QTc). Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/qtc.md", sha256 := "28a9a059b0f096e85a375b14ad7b99024c0f35ad878d0135af74998e22ef78f8" } }
    ]
    claims := #[
      { id := "correction-formulas"
        kind := .formula
        statement := "O aplicativo calcula Bazett, Fridericia, Framingham e Hodges. A SBC descreve limitações de Bazett fora de 60–90 bpm e admite correções lineares."
        sources := #[{ sourceId := "four-formulas", locator := "Methods, QT Correction, fórmulas QTcB, QTcFri, QTcFra e QTcH" }, { sourceId := "ref-1", locator := "SBC 2022, seção 9.1.1.5, limitações de Bazett com FC <60 ou >90 e menção às alternativas lineares" }]
        declarations := #["MedCalc.Calculators.Qtc.corrected", "MedCalc.Calculators.Qtc.Corrected.primary", "MedCalc.Calculators.Qtc.useBazett"]
        theorems := #["MedCalc.Calculators.Qtc.bazett_rate_interval"]
        support := .sourceVerified
        notes := "Conferidas as quatro equações com RR em segundos e QT expresso em milissegundos. A SBC cita Framingham e Hodges para frequências fora da faixa; a interface escolhe Framingham como principal nesse caso." },
      { id := "eligibility"
        kind := .domain
        statement := "O formulário aceita adultos com ritmo regular, QRS <120 ms, sem estimulação ventricular e com uma única fonte de frequência. Fora de 60–90 bpm a interface escolhe Framingham e inclui 500 ms na categoria marcada."
        sources := #[{ sourceId := "documentation-1", locator := "Escopo do formulário: adulto, ritmo regular, QRS <120 ms, seleção de fórmula e convenção no valor de 500 ms" }]
        declarations := #["MedCalc.Calculators.Qtc.parseRate", "MedCalc.Calculators.Qtc.parseInput", "MedCalc.Calculators.Qtc.applicabilityReason"]
        theorems := #["MedCalc.Calculators.Qtc.requires_one_rate", "MedCalc.Calculators.Qtc.simplified_qtc_requires_narrow_qrs_and_regular_unpaced_rhythm"]
        support := .projectDecision
        notes := "São escolhas explícitas da interface. As fontes clínicas sustentam as limitações das medidas e a existência de múltiplas fórmulas, sem impor esta configuração." },
      { id := "source-specific-bands"
        kind := .classification
        statement := "A SBC adota 450 e 470 ms como máximos em homens e mulheres e identifica <340 ms como QT curto. A AHA/ACCF informa percentis 99 de 470 e 480 ms e risco acentuado acima de 500 ms."
        sources := #[{ sourceId := "ref-1", locator := "SBC 2022, seção 9.1.1.5, máximos 450/470 ms e QT curto <340 ms" }, { sourceId := "ref-2", locator := "AHA/ACCF, Definition of Prolonged QT Interval, percentil 99 de 470/480 ms e preocupação com >500 ms" }]
        declarations := #["MedCalc.Calculators.Qtc.brazilianUpperLimit", "MedCalc.Calculators.Qtc.ahaUpperLimit", "MedCalc.Calculators.Qtc.classify", "MedCalc.Calculators.Qtc.interpret"]
        theorems := #["MedCalc.Calculators.Qtc.source_sex_specific_upper_limits", "MedCalc.Calculators.Qtc.cutoffs_apply_to_unrounded_qtc"]
        support := .sourceVerified
        notes := "A classificação usa o QTc bruto. A inclusão do ponto exatamente igual a 500 ms na faixa marcada é a convenção conservadora do aplicativo, registrada separadamente." }
    ]
    publicDocs := #[
      { toolId := some "qtc"
        method := "Correção do intervalo QT pela FC/RR e classificação contextual SBC 2022."
        population := "Adultos de 18–120 anos, ritmo regular sem estimulação ventricular e QRS <120 ms."
        variant := "A SBC cita alternativas lineares fora de 60–90 bpm. O aplicativo escolhe Framingham e inclui exatamente 500 ms no alerta de prolongamento marcado."
        calculation := "RR em segundos = RR em ms/1000 ou 60/FC. Bazett: QT/√RR; Fridericia: QT/∛RR; Framingham: QT + 154 × (1 − RR); Hodges: QT + 1,75 × (FC − 60). A fórmula principal é Bazett com FC 60–90 bpm, Framingham fora dessa faixa. A categoria usa o valor sem arredondamento."
        thresholds := "QTc <340 ms: curto; ≥500 ms: prolongamento marcado. Acima de 450 ms em homens ou 470 ms em mulheres: prolongado segundo a SBC; igualdade ao limite permanece na faixa inferior."
        interpretation := "Compare fórmulas e confirme medida manual em decisão crítica."
        limitations := "QRS ≥120 ms ou ritmo irregular/estimulado bloqueia a interpretação. QTc isolado não diagnostica QT longo ou torsades. Limites AHA de 470/480 ms diferem."
        inputs := #[
          { label := "QT, QRS e RR", unit := "ms", notes := some "QT 100–800; QRS 40–300; RR 240–3000" },
          { label := "FC", unit := "bpm", notes := some "20–250; FC ou RR, nunca ambos" },
          { label := "Idade, sexo e contexto rítmico", unit := "anos; categoria" }
        ]
        sources := #[
          { id := "vandenberk2016"
            reference := .evidence "four-formulas" none none
            role := "definition"
            supports := #["calculation", "thresholds", "interpretation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Methods, QT Correction, quatro fórmulas e unidades." },
          { id := "sbc-ecg2022"
            reference := .evidence "ref-1" (some "Samesima N, et al. Diretriz SBC de laudos eletrocardiográficos 2022. DOI:10.36660/abc.20220623.") (some "https://www.scielo.br/j/abc/a/4QcQvX3T6kZBjNQLzrt5cXj/?format=html")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Seção 9.1.3 conferida: Bazett limitado fora 60–90 bpm, alternativas lineares, limites 450/470 ms e QTcurto<340 ms. Não rechecadas as quatro fontes históricas de equações." }
        ]
        correspondence :=
          { status := "matched"
            summary := "As quatro equações e os limites SBC/AHA foram conferidos. Framingham fora da faixa de Bazett e a inclusão de 500 ms na categoria marcada são convenções explícitas do aplicativo." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Intervalo QT corrigido"
    category := "cardiovascular"
    description := "Corrige o QT por frequência cardíaca ou RR em adultos com ritmo regular e QRS estreito"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Vandenberk B, et al. Which QT Correction Formulae to Use for QT Monitoring? J Am Heart Assoc. 2016;5:e003264.",
      "SBC. Diretrizes sobre Análise e Emissão de Laudos Eletrocardiográficos, 2022. DOI: 10.36660/abc.20220623.",
      "Drew BJ, et al. Prevention of torsade de pointes in hospital settings. Circulation. 2010;121:1047–1060. DOI: 10.1161/CIRCULATIONAHA.109.192704."
    ]
    inputSchemaJson := inputSchema
    resultSchemaJson := Schema.object #[
      ("rrSeconds", Schema.number), ("heartRate", Schema.number),
      ("formulas", Schema.object #[
        ("bazett", Schema.number), ("fridericia", Schema.number), ("framingham", Schema.number), ("hodges", Schema.number)
      ]),
      ("primaryFormula", Schema.stringEnum #["bazett", "framingham"]),
      ("correctionStrategy", Schema.stringEnum #["bazett-standard-rate", "framingham-linear-outside-standard-rate"]),
      ("primaryQtc", Schema.number), ("primaryQtcBeforeDisplayRounding", Schema.number),
      ("brazilianUpperLimitMs", Schema.integer), ("ahaUpperLimitMs", Schema.integer),
      ("category", Schema.stringEnum #["short", "at-or-below-brazilian-upper-limit", "above-brazilian-upper-limit",
        "marked-prolongation"]),
      ("interpretation", ClinicalInterpretation.schema)
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Qtc
