module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Maggic

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "maggic-insuficiencia-cardiaca"
def clinicalVersion := "1.1.0"

private def ageRange := NumberRange.fromNats 18 120
private def ejectionFractionRange := NumberRange.fromNats 1 100
private def nyhaRange := NumberRange.fromNats 1 4
private def systolicRange := NumberRange.fromNats 50 260
private def bmiRange := NumberRange.fromNats 10 80
private def creatinineRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 20⟩

structure Input where
  age : Nat
  ejectionFraction : JsonNum
  nyha : Fin 4
  systolic : JsonNum
  bmi : JsonNum
  creatinine : JsonNum
  male : Bool
  smoker : Bool
  diabetes : Bool
  copd : Bool
  durationAtLeast18Months : Bool
  takingBetaBlocker : Bool
  takingAceiOrArb : Bool

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let ejectionFraction ← ejectionFractionRange.read json "ejectionFractionPercent"
  let nyhaIndex ← match json.getInt? "nyhaClass" with
    | some 1 => some (0 : Fin 4)
    | some 2 => some 1
    | some 3 => some 2
    | some 4 => some 3
    | _ => none
  let systolic ← systolicRange.read json "systolicBpMmHg"
  let bmi ← bmiRange.read json "bmiKgM2"
  let creatinine ← creatinineRange.read json "creatinineMgDl"
  let male ← match json.getStr? "sex" with
    | some "female" => some false
    | some "male" => some true
    | _ => none
  let smoker ← json.getBool? "isCurrentSmoker"
  let diabetes ← json.getBool? "hasDiabetes"
  let copd ← json.getBool? "hasCopd"
  let duration ← json.getBool? "hasHeartFailureDurationAtLeast18Months"
  let takingBetaBlocker ← json.getBool? "isTakingBetaBlocker"
  let takingAceiOrArb ← json.getBool? "isTakingAceiOrArb"
  return ⟨age.toNat, ejectionFraction, nyhaIndex, systolic, bmi, creatinine, male, smoker, diabetes,
    copd, duration, takingBetaBlocker, takingAceiOrArb⟩

private def below (value : JsonNum) (cutoff : Nat) : Bool :=
  (ExactRat.ofJsonNum value).lt (ExactRat.ofNat cutoff)

inductive EjectionGroup where
  | underThirty | thirtyToForty | atLeastForty
  deriving DecidableEq

def ejectionGroup (value : JsonNum) : EjectionGroup :=
  if below value 30 then .underThirty
  else if below value 40 then .thirtyToForty
  else .atLeastForty

def ejectionPoints (value : JsonNum) : Nat :=
  match ejectionGroup value with
  | .underThirty => if below value 20 then 7 else if below value 25 then 6 else 5
  | .thirtyToForty => if below value 35 then 3 else 2
  | .atLeastForty => 0

def ageBand (age : Nat) : Fin 7 :=
  if age < 55 then 0
  else ⟨1 + min ((age - 55) / 5) 5, by have bound := Nat.min_le_right ((age - 55) / 5) 5; omega⟩

def pressureBand (value : JsonNum) : Fin 6 :=
  if below value 110 then 0
  else if below value 120 then 1
  else if below value 130 then 2
  else if below value 140 then 3
  else if below value 150 then 4
  else 5

def ageBandPoints (group : EjectionGroup) (band : Fin 7) : Nat :=
  let table : Vector Nat 7 := match group with
    | .underThirty => #v[0, 1, 2, 4, 6, 8, 10]
    | .thirtyToForty => #v[0, 2, 4, 6, 8, 10, 13]
    | .atLeastForty => #v[0, 3, 5, 7, 9, 12, 15]
  table[band]

def pressureBandPoints (group : EjectionGroup) (band : Fin 6) : Nat :=
  let table : Vector Nat 6 := match group with
    | .underThirty => #v[5, 4, 3, 2, 1, 0]
    | .thirtyToForty => #v[3, 2, 1, 1, 0, 0]
    | .atLeastForty => #v[2, 1, 1, 0, 0, 0]
  table[band]

theorem highest_age_and_lowest_pressure_have_opposite_ef_gradients :
    ageBandPoints .underThirty 6 < ageBandPoints .thirtyToForty 6 ∧
    ageBandPoints .thirtyToForty 6 < ageBandPoints .atLeastForty 6 ∧
    pressureBandPoints .atLeastForty 0 < pressureBandPoints .thirtyToForty 0 ∧
    pressureBandPoints .thirtyToForty 0 < pressureBandPoints .underThirty 0 := by decide

theorem joint_ejection_age_pressure_bound (value : JsonNum) (age : Fin 7) (pressure : Fin 6) :
    ejectionPoints value + ageBandPoints (ejectionGroup value) age +
      pressureBandPoints (ejectionGroup value) pressure ≤ 22 := by
  cases group : ejectionGroup value with
  | underThirty =>
    have ageBound := (show ∀ band : Fin 7, ageBandPoints .underThirty band ≤ 10 by decide) age
    have pressureBound := (show ∀ band : Fin 6, pressureBandPoints .underThirty band ≤ 5 by decide) pressure
    have ejectionBound : ejectionPoints value ≤ 7 := by
      simp only [ejectionPoints, group]
      split <;> (try split) <;> decide
    omega
  | thirtyToForty =>
    have ageBound := (show ∀ band : Fin 7, ageBandPoints .thirtyToForty band ≤ 13 by decide) age
    have pressureBound := (show ∀ band : Fin 6, pressureBandPoints .thirtyToForty band ≤ 3 by decide) pressure
    have ejectionBound : ejectionPoints value ≤ 3 := by
      simp only [ejectionPoints, group]
      split <;> decide
    omega
  | atLeastForty =>
    have ageBound := (show ∀ band : Fin 7, ageBandPoints .atLeastForty band ≤ 15 by decide) age
    have pressureBound := (show ∀ band : Fin 6, pressureBandPoints .atLeastForty band ≤ 2 by decide) pressure
    simp only [ejectionPoints, group]
    omega

def nyhaPoints (nyha : Fin 4) : Nat := (#v[0, 2, 6, 8] : Vector Nat 4)[nyha]

def bmiPoints (bmi : JsonNum) : Nat :=
  if below bmi 15 then 6
  else if below bmi 20 then 5
  else if below bmi 25 then 3
  else if below bmi 30 then 2
  else 0

def creatinineUmol (value : JsonNum) : Float := value.toFloat * 88.4

def creatininePoints (umol : Float) : Nat :=
  if umol < 90 then 0
  else if umol < 110 then 1
  else if umol < 130 then 2
  else if umol < 150 then 3
  else if umol < 170 then 4
  else if umol < 210 then 5
  else if umol < 250 then 6
  else 8

private def weight (condition : Bool) (points : Nat) : Nat := if condition then points else 0

private theorem weight_le (condition : Bool) (points : Nat) : weight condition points ≤ points := by
  cases condition <;> simp [weight]

structure Points where
  male : Nat
  smoker : Nat
  diabetes : Nat
  copd : Nat
  duration : Nat
  noBetaBlocker : Nat
  noAceiOrArb : Nat
  ejection : Nat
  nyha : Nat
  creatinine : Nat
  bmi : Nat
  systolic : Nat
  age : Nat

def contributions (input : Input) : Points :=
  let group := ejectionGroup input.ejectionFraction
  { male := weight input.male 1
    smoker := weight input.smoker 1
    diabetes := weight input.diabetes 3
    copd := weight input.copd 2
    duration := weight input.durationAtLeast18Months 2
    noBetaBlocker := weight (!input.takingBetaBlocker) 3
    noAceiOrArb := weight (!input.takingAceiOrArb) 1
    ejection := ejectionPoints input.ejectionFraction
    nyha := nyhaPoints input.nyha
    creatinine := creatininePoints (creatinineUmol input.creatinine)
    bmi := bmiPoints input.bmi
    systolic := pressureBandPoints group (pressureBand input.systolic)
    age := ageBandPoints group (ageBand input.age) }

def Points.total (points : Points) : Nat :=
  points.male + points.smoker + points.diabetes + points.copd + points.duration +
    points.noBetaBlocker + points.noAceiOrArb + points.ejection + points.nyha +
    points.creatinine + points.bmi + points.systolic + points.age

theorem score_le_fifty_seven (input : Input) : (contributions input).total ≤ 57 := by
  have joint := joint_ejection_age_pressure_bound input.ejectionFraction
    (ageBand input.age) (pressureBand input.systolic)
  have nyha := (show ∀ index : Fin 4, nyhaPoints index ≤ 8 by decide) input.nyha
  have creatinine : creatininePoints (creatinineUmol input.creatinine) ≤ 8 := by
    unfold creatininePoints
    repeat' first | split | decide
  have bmi : bmiPoints input.bmi ≤ 6 := by
    unfold bmiPoints
    repeat' first | split | decide
  have male := weight_le input.male 1
  have smoker := weight_le input.smoker 1
  have diabetes := weight_le input.diabetes 3
  have copd := weight_le input.copd 2
  have duration := weight_le input.durationAtLeast18Months 2
  have beta := weight_le (!input.takingBetaBlocker) 3
  have ace := weight_le (!input.takingAceiOrArb) 1
  simp only [contributions, Points.total]
  omega

def mortalityTable : Vector (Nat × Nat) 51 := #v[
  (15, 39), (16, 43), (18, 48), (20, 52), (22, 58), (24, 63), (27, 70), (29, 77), (32, 84),
  (36, 92), (39, 102), (43, 111), (48, 122), (52, 134), (58, 146), (63, 160), (70, 175),
  (77, 191), (84, 209), (93, 227), (102, 247), (111, 269), (122, 292), (134, 316), (147, 342),
  (160, 369), (175, 397), (191, 427), (209, 458), (227, 490), (248, 523), (269, 556), (292, 590),
  (316, 625), (342, 658), (369, 692), (398, 725), (427, 756), (458, 787), (490, 815), (523, 842),
  (557, 866), (591, 889), (625, 908), (659, 926), (692, 941), (725, 953), (757, 964), (787, 973),
  (816, 980), (842, 985)
]

def mortality (points : Nat) : Option (Nat × Nat) :=
  if bound : points < 51 then some (mortalityTable.get ⟨points, bound⟩) else none

theorem mortality_is_unavailable_exactly_above_fifty (points : Nat) :
    mortality points = none ↔ 50 < points := by
  by_cases bound : points < 51 <;> simp [mortality, bound] <;> omega

theorem three_year_risk_exceeds_one_year_risk_below_one_hundred :
    ∀ points : Fin 51, (mortalityTable.get points).1 < (mortalityTable.get points).2 ∧
      (mortalityTable.get points).2 < 1000 := by decide

theorem both_mortality_estimates_increase_at_each_table_step :
    ∀ points : Fin 50,
      (mortalityTable.get points.castSucc).1 < (mortalityTable.get points.succ).1 ∧
      (mortalityTable.get points.castSucc).2 < (mortalityTable.get points.succ).2 := by decide

def originalGroup (score : Nat) : Fin 6 :=
  if score ≤ 16 then 0
  else if score ≤ 20 then 1
  else if score ≤ 24 then 2
  else if score ≤ 28 then 3
  else if score ≤ 32 then 4
  else 5

private def originalGroupLabel (group : Fin 6) : String :=
  (#v["grupo 1 (0-16 pontos)", "grupo 2 (17-20 pontos)", "grupo 3 (21-24 pontos)",
    "grupo 4 (25-28 pontos)", "grupo 5 (29-32 pontos)", "grupo 6 (≥33 pontos)"] : Vector String 6)[group]

inductive BrazilianBand where
  | low | moderate | high
  deriving DecidableEq

def brazilianBand (score : Nat) : BrazilianBand :=
  if score ≤ 20 then .low else if score ≤ 28 then .moderate else .high

theorem brazilian_risk_cutoffs (points : Nat) :
    (brazilianBand points = .low ↔ points ≤ 20) ∧
    (brazilianBand points = .moderate ↔ 21 ≤ points ∧ points ≤ 28) ∧
    (brazilianBand points = .high ↔ 29 ≤ points) := by
  by_cases lower : points ≤ 20 <;> by_cases upper : points ≤ 28 <;>
    simp [brazilianBand, lower, upper] <;> omega

private def BrazilianBand.key : BrazilianBand → String
  | .low => "low"
  | .moderate => "moderate"
  | .high => "high"

private def BrazilianBand.label : BrazilianBand → String
  | .low => "baixo (≤20 pontos)"
  | .moderate => "moderado (21–28 pontos)"
  | .high => "alto (≥29 pontos)"

private def BrazilianBand.severity : BrazilianBand → Severity
  | .low => .low
  | .moderate => .moderate
  | .high => .high

private def BrazilianBand.tone : BrazilianBand → Tone
  | .low => .info
  | .moderate => .warning
  | .high => .danger

private def percent (tenths : Nat) : JsonNum := JsonNum.ofScaled (Int.ofNat tenths) 1

private def makeNumeric (label : String) (value : JsonNum) (points : Nat)
    (unit : Option String := none) : BreakdownItem :=
  { label, value := .num value, unit, points := some (JsonNum.ofNat points) }

private def makeBoolean (label : String) (value : Bool) (points : Nat) : BreakdownItem :=
  { label, value := .str (if value then "sim" else "não"), points := some (JsonNum.ofNat points) }

def calculate (input : Input) : SimpleClinicalResult :=
  let points := contributions input
  let total := points.total
  let group := originalGroup total
  let groupLabel := originalGroupLabel group
  let brazil := brazilianBand total
  let estimate := mortality total
  let mortalityMetrics : Array ResultMetric := match estimate with
    | some (one, three) => #[
      { label := "Mortalidade em 1 ano", value := .num (percent one), unit := some "%" },
      { label := "Mortalidade em 3 anos", value := .num (percent three), unit := some "%" }
    ]
    | none => #[{ label := "Mortalidade estimada", value := .str "fora da tabela publicada de 0 a 50 pontos" }]
  let summaryStart := s!"MAGGIC {total}: risco {brazil.label} na validação brasileira; {groupLabel}; "
  let summary := summaryStart ++ match estimate with
    | some (one, three) =>
      s!"mortalidade original em 1 ano {formatInputNumber (percent one)}% e em 3 anos {formatInputNumber (percent three)}%."
    | none => "escore fora da tabela publicada de mortalidade 0–50."
  let moderateWarnings : Array ClinicalWarning :=
    if brazil == .moderate then #[
      { level := .caution
        message := "Na validação brasileira de 2026, a mortalidade observada foi maior que a prevista no estrato moderado; interprete 21–28 pontos com cautela." }
    ] else #[]
  let mortalityFields := match estimate with
    | some (one, three) => #[("oneYearMortalityPercent", Value.num (percent one)),
        ("threeYearMortalityPercent", Value.num (percent three))]
    | none => #[]
  { title := "MAGGIC"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := brazil.tone
    metrics := some (#[
      { label := "Faixa do escore", value := .str "0 a 52 pontos observados" },
      { label := "Estrato brasileiro (2026)", value := .str brazil.label },
      { label := "Grupo original", value := .str groupLabel }
    ] ++ mortalityMetrics)
    breakdown := some #[
      makeBoolean "Sexo masculino" input.male points.male,
      makeBoolean "Tabagismo atual" input.smoker points.smoker,
      makeBoolean "Diabetes" input.diabetes points.diabetes,
      makeBoolean "DPOC" input.copd points.copd,
      makeBoolean "IC ≥18 meses" input.durationAtLeast18Months points.duration,
      makeBoolean "Sem betabloqueador" (!input.takingBetaBlocker) points.noBetaBlocker,
      makeBoolean "Sem IECA/BRA" (!input.takingAceiOrArb) points.noAceiOrArb,
      makeNumeric "Fração de ejeção" input.ejectionFraction points.ejection (some "%"),
      makeNumeric "NYHA" (JsonNum.ofNat (input.nyha.val + 1)) points.nyha,
      makeNumeric "Creatinina" (toJsonNum (roundFloatTo (creatinineUmol input.creatinine) 1)) points.creatinine
        (some "µmol/L"),
      makeNumeric "IMC" input.bmi points.bmi (some "kg/m²"),
      makeNumeric "Pressão sistólica" input.systolic points.systolic (some "mmHg"),
      makeNumeric "Idade" (JsonNum.ofNat input.age) points.age (some "anos")
    ]
    interpretation := {
      severity := brazil.severity
      summary
      recommendationLevel := .notApplicable
      recommendations := #[
        "Use o resultado apenas como complemento à avaliação prognóstica e à decisão compartilhada em insuficiência cardíaca crônica."
      ]
      warnings := moderateWarnings ++ #[
        { level := .caution
          message := "O modelo reflete tratamento da era pré-ARNI, antagonista mineralocorticoide e inibidor de SGLT2; responda IECA/BRA exatamente como no instrumento original e não substitua automaticamente por ARNI." },
        { level := .info
          message := "O PCDT brasileiro de 2024 não usa o MAGGIC para definir acesso ou terapia; a tabela original de Pocock et al. não substitui trajetória clínica nem julgamento profissional." }
      ] }
    extraFields := #[("score", Value.ofNat total), ("riskGroup", Value.ofNat (group.val + 1)),
      ("brazilianRiskBand", .str brazil.key)] ++ mortalityFields }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "highest_age_and_lowest_pressure_have_opposite_ef_gradients",
      "combined_ejection_fraction_age_pressure_bound_and_57_point_total_bound",
      "both_mortality_columns_increase_and_three_year_risk_exceeds_one_year_risk",
      "no_mortality_estimate_above_fifty",
      "brazilian_risk_band_boundaries_20_21_and_28_29"
    ]
    unverifiedScope := #[
      "Prognostic scope is stable adult chronic heart failure. Inputs, duration and medication classes are supplied by the caller, with no automatic ARNI equivalence or treatment indication.",
      "The positive heart-failure-duration term follows the direction reported in Pocock et al. Table 2 and uses the app's inclusive 18-month convention. Figure 2 words the duration row differently.",
      "Serum creatinine preserves the earlier binary64 mg/dL to µmol/L conversion and display rounding. These numerical behaviors are checked empirically.",
      "The original cohort observed 0–52 points, while the combination of component extremes can reach 57. Table 4 supplies estimates for 0–50 only and takes precedence over approximate examples in the text.",
      "The 2026 Brazilian outpatient validation underpredicted mortality in the low and moderate groups and slightly overpredicted it in the high group. Calibration for new populations and treatment eras is outside the proof."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe variáveis válidas para o MAGGIC."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "kdigo-units"
      citation := "KDIGO. 2024 Clinical Practice Guideline for the Evaluation and Management of Chronic Kidney Disease. Kidney Int. 2024;105(4S):S117–S314. Conversion factors, p. S128."
      url := "https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf"
      version := "KDIGO 2024, Kidney International 105, Supplement 4S" },
    { id := "reference-1"
      citation := "Pocock SJ, et al. Eur Heart J. 2013;34(19):1404-1413, Table 2, Figure 2, Table 4 and Figure 5. https://academic.oup.com/eurheartj/article-pdf/34/19/1404/17894844/ehs337.pdf"
      url := "https://academic.oup.com/eurheartj/article-pdf/34/19/1404/17894844/ehs337.pdf"
      version := "Ano(s) explicitado(s) na referência: 2013" },
    { id := "reference-2"
      citation := "Paula GG, et al. Arq Bras Cardiol. 2026;123(3):e20250614. https://pmc.ncbi.nlm.nih.gov/articles/PMC13128214/"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC13128214/"
      version := "Ano(s) explicitado(s) na referência: 2026" },
    { id := "reference-3"
      citation := "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024. https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca"
      url := "https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca"
      version := "Ano(s) explicitado(s) na referência: 2024" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "MAGGIC combina treze preditores de insuficiência cardíaca crônica; idade e PAS interagem com o grupo de fração de ejeção, e creatinina é convertida de mg/dL para µmol/L por 88,4."
      sources := #[{ sourceId := "reference-1", locator := "Pocock et al., Tabelas 1–2 e Figura 2, 13 variáveis e pesos por categoria de fração de ejeção" }, { sourceId := "reference-2", locator := "Métodos, cálculo do MAGGIC com 13 preditores" }, { sourceId := "kdigo-units", locator := "Conversion factors, p. S128, Creatinine, mg/dl × 88.4 → µmol/l" }]
      declarations := #["MedCalc.Calculators.Maggic.ejectionGroup", "MedCalc.Calculators.Maggic.ejectionPoints", "MedCalc.Calculators.Maggic.ageBandPoints", "MedCalc.Calculators.Maggic.pressureBandPoints", "MedCalc.Calculators.Maggic.creatinineUmol", "MedCalc.Calculators.Maggic.contributions", "MedCalc.Calculators.Maggic.Points.total"]
      theorems := #["MedCalc.Calculators.Maggic.highest_age_and_lowest_pressure_have_opposite_ef_gradients", "MedCalc.Calculators.Maggic.joint_ejection_age_pressure_bound", "MedCalc.Calculators.Maggic.score_le_fifty_seven"]
      support := .sourceVerified
      notes := "A Figura 2 traz creatinina em µmol/L e as faixas de idade, mas imprime <55 e 56–59. O aplicativo inclui 55 no segundo intervalo. Para duração de IC, a Tabela 2 e o texto associam maior risco à doença mais antiga, enquanto a figura descreve o sentido inverso. A Tabela 1 inclui 18 meses no grupo de maior duração." },
    { id := "classification-2"
      kind := .classification
      statement := "A tabela original de mortalidade em um e três anos cobre 0–50; acima de 50 não há probabilidade inventada. As faixas brasileiras são ≤20, 21–28 e ≥29."
      sources := #[{ sourceId := "reference-1", locator := "Tabela 4, mortalidade em um e três anos para cada escore inteiro de 0 a 50" }, { sourceId := "reference-2", locator := "Métodos, grupos de baixo (≤20), moderado (21–28) e alto risco (≥29) e calibração na coorte brasileira" }]
      declarations := #["MedCalc.Calculators.Maggic.mortalityTable", "MedCalc.Calculators.Maggic.mortality", "MedCalc.Calculators.Maggic.originalGroup", "MedCalc.Calculators.Maggic.brazilianBand", "MedCalc.Calculators.Maggic.calculate"]
      theorems := #["MedCalc.Calculators.Maggic.mortality_is_unavailable_exactly_above_fifty", "MedCalc.Calculators.Maggic.three_year_risk_exceeds_one_year_risk_below_one_hundred", "MedCalc.Calculators.Maggic.both_mortality_estimates_increase_at_each_table_step", "MedCalc.Calculators.Maggic.brazilian_risk_cutoffs"]
      support := .sourceVerified
      notes := "As 51 linhas da Tabela 4 foram comparadas aos 102 valores no núcleo. Os grupos do estudo brasileiro descrevem essa coorte. Sua mortalidade observada diferiu da predita." }
  ]
  publicDocs := #[
    { toolId := some "maggic-insuficiencia-cardiaca"
      method := "Escore prognóstico MAGGIC por tabela inteira de 13 preditores."
      population := "Adultos com IC crônica e fração de ejeção reduzida ou preservada."
      variant := "MAGGIC inteiro original; grupos brasileiros adicionais separados da tabela original de mortalidade."
      calculation := "Soma tabelas de idade/PAS condicionadas à FE e pontos de FE, NYHA, creatinina e IMC. Acrescenta masculino 1, fumo 1, DM 3, DPOC 2, duração ≥18 meses 2, ausência de betabloqueador 3 e ausência de IECA/BRA 1. Mortalidade em 1 e 3 anos é consultada em tabela direta de escores 0–50; acima de 50 não extrapola."
      thresholds := "Grupos originais: ≤16, 17–20, 21–24, 25–28, 29–32 e ≥33. Faixas brasileiras exibidas: ≤20, 21–28 e ≥29."
      interpretation := "Estimativa prognóstica complementar, sem definição de acesso a tratamento."
      limitations := "As taxas e a estratificação brasileira foram conferidas. Tratamento histórico limita a calibração atual; não inferir uso de IECA/BRA a partir do uso de ARNI."
      inputs := #[
        { label := "Idade, sexo, FE e NYHA", unit := "anos; categoria; %; I–IV" },
        { label := "PAS, IMC e creatinina", unit := "mmHg; kg/m²; mg/dL", notes := some "Creatinina ×88,4 para µmol/L" },
        { label := "Tabagismo, DM, DPOC, duração da IC ≥18 meses, betabloqueador e IECA/BRA", unit := "sim/não" }
      ]
      sources := #[
        { id := "paula2026"
          reference := .evidence "reference-2" (some "Paula GG, et al. Arq Bras Cardiol. 2026;123:e20250614.") none
          role := "context"
          supports := #["calculation", "thresholds", "interpretation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidos os cortes ≤20, 21–28, ≥29 e as mortalidades observadas e previstas na coorte brasileira." },
        { id := "pocock2013"
          reference := .publicContext "Pocock SJ, et al. Eur Heart J. 2013;34:1404–1413." (some "https://pubmed.ncbi.nlm.nih.gov/23095984/")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Figura 2, grupos da FE e pesos dos 13 fatores; Tabela 4, 51 pares de mortalidade a um e três anos. A Tabela 2 associa maior risco à maior duração de IC. A Tabela 1 inclui 18 meses no grupo de maior duração." }
      ]
      correspondence :=
        { status := "divergence"
          summary := "Conferidas a Figura 2 e as 102 estimativas da Tabela 4. A Tabela 2 associa maior risco a IC com maior duração, embora a Figura 2 imprima uma descrição invertida; a Tabela 1 e a interface incluem 18 meses no grupo de maior duração. Aos 55 anos aplica-se a faixa de 55–59." }
      discrepancies := #[
        { claim := "O item de duração da insuficiência cardíaca tem o mesmo sentido na Figura 2 e nas tabelas."
          observed := "A Figura 2 inverte o item de duração. A Tabela 2 associa maior risco a maior duração, e a Tabela 1 inclui 18 meses nesse grupo."
          sources := #["pocock2013"]
          nature := "Divergência de redação sobre a duração de IC."
          humanDecision := "Atribuir 2 pontos quando a duração confirmada for de pelo menos 18 meses." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore MAGGIC (Insuficiência Cardíaca)"
    category := "cardiovascular"
    description := "Prognóstico de mortalidade em 1 e 3 anos na insuficiência cardíaca crônica pelo MAGGIC"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "KDIGO. 2024 Clinical Practice Guideline for the Evaluation and Management of Chronic Kidney Disease. Kidney Int. 2024;105(4S):S117–S314. Conversion factors, p. S128.",
      "Pocock SJ, et al. Eur Heart J. 2013;34(19):1404-1413, Table 2, Figure 2, Table 4 and Figure 5. https://academic.oup.com/eurheartj/article-pdf/34/19/1404/17894844/ehs337.pdf",
      "Paula GG, et al. Arq Bras Cardiol. 2026;123(3):e20250614. https://pmc.ncbi.nlm.nih.gov/articles/PMC13128214/",
      "Ministério da Saúde. PCDT da Insuficiência Cardíaca com Fração de Ejeção Reduzida. Portaria Conjunta SAES/SECTICS nº 10/2024. https://www.gov.br/conitec/pt-br/midias/protocolos/pcdt-de-insuficiencia-cardiaca"
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true),
      ("ejectionFractionPercent", ejectionFractionRange.schema),
      ("nyhaClass", nyhaRange.schema true),
      ("systolicBpMmHg", systolicRange.schema),
      ("bmiKgM2", bmiRange.schema),
      ("creatinineMgDl", creatinineRange.schema),
      ("sex", Schema.stringEnum #["female", "male"]),
      ("isCurrentSmoker", Schema.boolean),
      ("hasDiabetes", Schema.boolean),
      ("hasCopd", Schema.boolean),
      ("hasHeartFailureDurationAtLeast18Months", Schema.boolean),
      ("isTakingBetaBlocker", Schema.boolean),
      ("isTakingAceiOrArb", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 57).schema true),
      ("riskGroup", (NumberRange.fromNats 1 6).schema true),
      ("brazilianRiskBand", Schema.stringEnum #["low", "moderate", "high"])
    ] ((NumberRange.fromNats 0 57).schema true) #[
      ("oneYearMortalityPercent", (NumberRange.fromNats 0 100).schema),
      ("threeYearMortalityPercent", (NumberRange.fromNats 0 100).schema)
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Maggic
