module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.GlasgowBlatchford

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "upper-gi-bleed"
def clinicalVersion := "1.1.1"

inductive UreaUnit where
  | bunMgDl | ureaMgDl | ureaMmolL

def UreaUnit.key : UreaUnit → String
  | .bunMgDl => "bun-mg-dl"
  | .ureaMgDl => "urea-mg-dl"
  | .ureaMmolL => "urea-mmol-l"

def UreaUnit.range : UreaUnit → NumberRange
  | .bunMgDl => NumberRange.fromNats 0 300
  | .ureaMgDl => NumberRange.fromNats 0 900
  | .ureaMmolL => NumberRange.fromNats 0 150

def UreaUnit.toUreaMmolL (unit : UreaUnit) (measured : ExactRat) : ExactRat :=
  match unit with
  | .bunMgDl => (measured.mul (ExactRat.ofNat 5)).divPosNat 14 (by decide)
  | .ureaMgDl => measured.divPosNat 6 (by decide)
  | .ureaMmolL => measured

private def labUnits : Array UreaUnit := #[.bunMgDl, .ureaMgDl, .ureaMmolL]

inductive Sex where
  | male | female

structure Input where
  ureaUnit : UreaUnit
  ureaValue : JsonNum
  hemoglobinGdl : Float
  sex : Sex
  systolicBloodPressure : Float
  pulse : Float
  melena : Bool
  syncope : Bool
  hepaticDisease : Bool
  cardiacFailure : Bool

private def ageRange := NumberRange.fromNats 18 130
private def hemoglobinRange := NumberRange.fromNats 1 25
private def systolicRange := NumberRange.fromNats 40 300
private def pulseRange := NumberRange.fromNats 20 250

def parseInput (json : Value) : Option Input := do
  let _ ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let bun ← json.getField? "bun"
  let key ← bun.getStr? "unit"
  let ureaUnit ← labUnits.find? (fun unit => unit.key == key)
  let urea ← ureaUnit.range.read bun "value"
  let hemoglobin ← hemoglobinRange.read json "hemoglobin"
  let sex ← match json.getStr? "sex" with
    | some "male" => some Sex.male
    | some "female" => some Sex.female
    | _ => none
  let systolic ← systolicRange.read json "systolicBloodPressure"
  let pulse ← pulseRange.read json "pulse"
  let melena ← json.getBool? "melena"
  let syncope ← json.getBool? "syncope"
  let hepaticDisease ← json.getBool? "hepaticDisease"
  let cardiacFailure ← json.getBool? "cardiacFailure"
  return ⟨ureaUnit, urea, hemoglobin.toFloat, sex, systolic.toFloat, pulse.toFloat,
    melena, syncope, hepaticDisease, cardiacFailure⟩

def scoreUrea (ureaMmolL : ExactRat) : Nat :=
  if ureaMmolL.ge (ExactRat.ofNat 25) then 6
  else if ureaMmolL.ge (ExactRat.ofNat 10) then 4
  else if ureaMmolL.ge (ExactRat.ofNat 8) then 3
  else if ureaMmolL.ge (ExactRat.ofJsonNum (JsonNum.ofScaled 65 1)) then 2
  else 0

def scoreHemoglobin (hemoglobinGdl : Float) (sex : Sex) : Nat :=
  if hemoglobinGdl < 10 then 6
  else match sex with
    | .male =>
      if hemoglobinGdl < 12 then 3
      else if hemoglobinGdl < 13 then 1
      else 0
    | .female => if hemoglobinGdl < 12 then 1 else 0

def scoreSystolic (systolicBloodPressure : Float) : Nat :=
  if systolicBloodPressure < 90 then 3
  else if systolicBloodPressure < 100 then 2
  else if systolicBloodPressure < 110 then 1
  else 0

private def award (present : Bool) (points : Nat) : Nat :=
  if present then points else 0

structure Components where
  bun : Nat
  hemoglobin : Nat
  systolicBloodPressure : Nat
  pulse : Nat
  melena : Nat
  syncope : Nat
  hepaticDisease : Nat
  cardiacFailure : Nat

def convertedUrea (input : Input) : ExactRat :=
  input.ureaUnit.toUreaMmolL (ExactRat.ofJsonNum input.ureaValue)

def components (input : Input) : Components :=
  { bun := scoreUrea (convertedUrea input)
    hemoglobin := scoreHemoglobin input.hemoglobinGdl input.sex
    systolicBloodPressure := scoreSystolic input.systolicBloodPressure
    pulse := award (decide (100 ≤ input.pulse)) 1
    melena := award input.melena 1
    syncope := award input.syncope 2
    hepaticDisease := award input.hepaticDisease 2
    cardiacFailure := award input.cardiacFailure 2 }

def Components.score (c : Components) : Nat :=
  c.bun + c.hemoglobin + c.systolicBloodPressure + c.pulse + c.melena +
  c.syncope + c.hepaticDisease + c.cardiacFailure

def Components.toJson (c : Components) : Value :=
  .obj #[
    ("bun", Value.ofNat c.bun),
    ("hemoglobin", Value.ofNat c.hemoglobin),
    ("systolicBloodPressure", Value.ofNat c.systolicBloodPressure),
    ("pulse", Value.ofNat c.pulse),
    ("melena", Value.ofNat c.melena),
    ("syncope", Value.ofNat c.syncope),
    ("hepaticDisease", Value.ofNat c.hepaticDisease),
    ("cardiacFailure", Value.ofNat c.cardiacFailure)
  ]

private theorem urea_bound (value : ExactRat) : scoreUrea value ≤ 6 := by
  unfold scoreUrea
  split <;> (try split) <;> (try split) <;> (try split) <;> decide

private theorem hemoglobin_bound (value : Float) (sex : Sex) : scoreHemoglobin value sex ≤ 6 := by
  cases sex <;> simp only [scoreHemoglobin] <;>
    split <;> (try split) <;> (try split) <;> decide

private theorem systolic_bound (value : Float) : scoreSystolic value ≤ 3 := by
  unfold scoreSystolic
  split <;> (try split) <;> (try split) <;> decide

private theorem award_bound (present : Bool) (points : Nat) : award present points ≤ points := by
  cases present <;> simp [award]

theorem score_at_most_twenty_three (input : Input) : (components input).score ≤ 23 := by
  have bun := urea_bound (convertedUrea input)
  have hb := hemoglobin_bound input.hemoglobinGdl input.sex
  have systolic := systolic_bound input.systolicBloodPressure
  have pulse := award_bound (decide (100 ≤ input.pulse)) 1
  have melena := award_bound input.melena 1
  have syncope := award_bound input.syncope 2
  have hepatic := award_bound input.hepaticDisease 2
  have cardiac := award_bound input.cardiacFailure 2
  simp only [components, Components.score]
  omega

theorem urea_top_band_starts_at_twenty_five (value : ExactRat) :
    scoreUrea value = 6 ↔ value.ge (ExactRat.ofNat 25) = true := by
  unfold scoreUrea
  split <;> (try split) <;> (try split) <;> (try split) <;> simp_all

theorem urea_first_positive_band (value : ExactRat) :
    scoreUrea value = 2 ↔ value.ge (ExactRat.ofNat 25) = false ∧ value.ge (ExactRat.ofNat 10) = false ∧ value.ge (ExactRat.ofNat 8) = false ∧ value.ge (ExactRat.ofJsonNum (JsonNum.ofScaled 65 1)) = true := by
  unfold scoreUrea
  split <;> (try split) <;> (try split) <;> (try split) <;> simp_all

theorem converted_urea_boundaries (unit : UreaUnit) :
    let cutoffs := match unit with
      | .bunMgDl => [JsonNum.ofScaled 182 1, JsonNum.ofScaled 224 1, JsonNum.ofNat 28, JsonNum.ofNat 70]
      | .ureaMgDl => [39, 48, 60, 150].map JsonNum.ofNat
      | .ureaMmolL => [JsonNum.ofScaled 65 1, JsonNum.ofNat 8, JsonNum.ofNat 10, JsonNum.ofNat 25]
    cutoffs.map (fun x => scoreUrea (unit.toUreaMmolL (ExactRat.ofJsonNum x))) = [2, 3, 4, 6] := by
  cases unit <;> decide

theorem severe_anemia_same_weight_for_either_sex (value : Float) (sex : Sex)
    (belowTen : value < 10) : scoreHemoglobin value sex = 6 := by
  simp [scoreHemoglobin, belowTen]

theorem female_hemoglobin_ten_to_twelve_scores_one (value : Float)
    (atLeastTen : ¬value < 10) (belowTwelve : value < 12) :
    scoreHemoglobin value .female = 1 := by
  simp [scoreHemoglobin, atLeastTen, belowTwelve]

theorem male_hemoglobin_ten_to_twelve_scores_three (value : Float)
    (atLeastTen : ¬value < 10) (belowTwelve : value < 12) :
    scoreHemoglobin value .male = 3 := by
  simp [scoreHemoglobin, atLeastTen, belowTwelve]

def isVeryLow (score : Nat) : Bool := decide (score ≤ 1)

theorem very_low_risk_iff (score : Nat) : isVeryLow score = true ↔ score ≤ 1 := by
  simp [isVeryLow]

def interpret (score : Nat) : ClinicalInterpretation :=
  let veryLow := isVeryLow score
  let category := if veryLow then "faixa de risco muito baixo (0–1)" else "acima da faixa de risco muito baixo (>1)"
  { severity := if veryLow then .low else if 12 ≤ score then .high else .moderate
    summary := s!"Glasgow-Blatchford {score}: {category}."
    recommendationLevel := .consider
    recommendations := #[
      if veryLow then
        "Diretrizes internacionais permitem considerar manejo ambulatorial com endoscopia ambulatorial quando o paciente está estável e não há outro motivo para internação."
      else
        "GBS >1 não atende ao critério internacional de muito baixo risco; defina internação e endoscopia pelo quadro e protocolo local."
    ]
    warnings := #[
      { level := .caution
        message := "O GBS é pré-endoscópico e não substitui ressuscitação, avaliação de choque, anticoagulação, cirrose, sangramento maciço ou julgamento gastroenterológico." }
    ] }

def calculate (input : Input) : Value :=
  let scored := components input
  let points := scored.score
  let tenths := (convertedUrea input).roundScaled 1
  .obj #[
    ("score", Value.ofNat points),
    ("riskBand", .str (if isVeryLow points then "very-low" else "higher-risk")),
    ("components", scored.toJson),
    ("bunUreaMmolL", Value.ofScaled tenths 1),
    ("interpretation", (interpret points).toJson)
  ]

theorem interpretation_never_assigns_disposition (score : Nat) :
    (interpret score).recommendationLevel = .consider := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "score_bound_at_twenty_three",
      "first_positive_and_highest_urea_bands",
      "exact_urea_boundaries_in_each_supported_unit",
      "hemoglobin_cutoffs_at_ten_and_twelve_by_sex",
      "very_low_risk_is_zero_or_one",
      "interpretation_reserves_disposition_for_clinical_assessment"
    ]
    unverifiedScope := #[
      "The original table uses urea mmol/L. The app uses approximate conversions of BUN mg/dL ÷ 2.8 and urea mg/dL ÷ 6 with exact rational arithmetic and rounds only displayed urea.",
      "The original report identified score zero as low risk. The current 0–1 band follows later validation and guidance. The app's additional severity presentation at 12 is not a disposition threshold."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input)
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Entrada inválida para Glasgow-Blatchford."

def evidence : ScientificEvidence := {
  sources := #[
    { id := "ukrr-units"
      citation := "UK Renal Registry. 18th Annual Report, Appendix J: Laboratory Conversion Factors. Nephron 132(Suppl 1):363–364, 2016. DOI 10.1159/000444836."
      url := "https://www.ukkidney.org/sites/renal.org/files/App%20J_1.pdf"
      version := "18th Annual Report, 2016, Appendix J" },
    { id := "reference-1"
      citation := "Blatchford O, et al. Lancet. 2000;356(9238):1318-1321, Table 1. DOI: 10.1016/S0140-6736(00)02816-6"
      url := "https://doi.org/10.1016/S0140-6736(00)02816-6"
      version := "Ano(s) explicitado(s) na referência: 2000" },
    { id := "reference-2"
      citation := "Stanley AJ, et al. BMJ. 2017;356:i6432. DOI: 10.1136/bmj.i6432"
      url := "https://doi.org/10.1136/bmj.i6432"
      version := "Ano(s) explicitado(s) na referência: 2017" },
    { id := "reference-3"
      citation := "Laine L, et al. Am J Gastroenterol. 2021;116(5):899-917. DOI: 10.14309/ajg.0000000000001245"
      url := "https://doi.org/10.14309/ajg.0000000000001245"
      version := "Ano(s) explicitado(s) na referência: 2021" },
    { id := "reference-4"
      citation := "Gralnek IM, et al. ESGE Guideline Update on peptic ulcer bleeding. Endoscopy. 2026;58(8):899-924. DOI: 10.1055/a-2863-8314"
      url := "https://www.esge.com/assets/downloads/pdfs/guidelines/2026_a-2863-8314.pdf"
      version := "Diretriz ESGE 2026, Endoscopy 58:899–924" },
      { id := "nice-table"
        citation := "NICE CG141. Acute upper gastrointestinal bleeding: full guideline, Table 9."
        url := "https://www.nice.org.uk/guidance/cg141/documents/acute-upper-gi-bleeding-full-guideline2"
        version := "2012" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "GBS soma ureia, hemoglobina por sexo, pressão sistólica, frequência cardíaca, melena, síncope, doença hepática e insuficiência cardíaca; a pontuação varia de 0 a 23."
      sources := #[{ sourceId := "nice-table", locator := "Tabela 9, página 45" }]
      declarations := #["MedCalc.Calculators.GlasgowBlatchford.UreaUnit.toUreaMmolL", "MedCalc.Calculators.GlasgowBlatchford.convertedUrea", "MedCalc.Calculators.GlasgowBlatchford.scoreUrea", "MedCalc.Calculators.GlasgowBlatchford.scoreHemoglobin", "MedCalc.Calculators.GlasgowBlatchford.scoreSystolic", "MedCalc.Calculators.GlasgowBlatchford.components", "MedCalc.Calculators.GlasgowBlatchford.Components.score"]
      theorems := #["MedCalc.Calculators.GlasgowBlatchford.score_at_most_twenty_three", "MedCalc.Calculators.GlasgowBlatchford.urea_top_band_starts_at_twenty_five", "MedCalc.Calculators.GlasgowBlatchford.severe_anemia_same_weight_for_either_sex"]
      support := .sourceVerified
      notes := "Cada faixa e peso foi conferido na tabela 9 do NICE. A hemoglobina foi convertida de g/L para g/dL. As divisões para aceitar outras unidades de ureia são decisões do aplicativo." },
    { id := "urea-conversion"
      kind := .formula
      statement := "BUN em mg/dL é dividido por 2,8 e ureia em mg/dL por 6. A pontuação usa aritmética racional exata com esses fatores aproximados."
      sources := #[{ sourceId := "ukrr-units", locator := "Appendix J, Conversion factors from SI units, linhas Urea e Urea nitrogen" }]
      declarations := #["MedCalc.Calculators.GlasgowBlatchford.UreaUnit.toUreaMmolL", "MedCalc.Calculators.GlasgowBlatchford.convertedUrea"]
      theorems := #["MedCalc.Calculators.GlasgowBlatchford.converted_urea_boundaries"]
      support := .sourceVerified
      notes := "O UK Renal Registry publica 6,0 mg/dL de ureia e 2,8 mg/dL de nitrogênio ureico por mmol/L. Conferida a conversão inversa usada pelo aplicativo. A precisão limitada desses fatores vem da tabela. A pontuação usa o valor racional antes do arredondamento de exibição." },
    { id := "classification-2"
      kind := .classification
      statement := "GBS 0–1 identifica o grupo de risco muito baixo; a interpretação exige contexto e não decide alta isoladamente."
      sources := #[{ sourceId := "reference-2", locator := "Tabela 3 e discussão, predição de intervenção e morte" }, { sourceId := "reference-3", locator := "ACG 2021, recomendação 1" }, { sourceId := "reference-4", locator := "ESGE 2026, Tabela 1 e §1.3 Patient risk stratification, recomendação de GBS ≤1" }]
      declarations := #["MedCalc.Calculators.GlasgowBlatchford.isVeryLow", "MedCalc.Calculators.GlasgowBlatchford.interpret", "MedCalc.Calculators.GlasgowBlatchford.calculate"]
      theorems := #["MedCalc.Calculators.GlasgowBlatchford.very_low_risk_iff", "MedCalc.Calculators.GlasgowBlatchford.interpretation_never_assigns_disposition"]
      support := .sourceVerified
      notes := "Conferido o corte ≤1 na coorte de Stanley, no ACG e no PDF integral da ESGE 2026. A diretriz NICE 1.1.2 usa 0 para considerar alta precoce. O escore não estabelece o destino individual." }
  ]
  publicDocs := #[
    { toolId := some "upper-gi-bleed"
      method := "Glasgow-Blatchford pré-endoscópico para necessidade de tratamento e prognóstico."
      population := "Adultos com HDA; idade de 18–130 anos confirma o escopo, sem pontuar."
      variant := "GBS com limiar contemporâneo ≤1, distinguido da derivação original."
      calculation := "Ureia em mmol/L = BUN em mg/dL /2,8 ou ureia em mg/dL /6. Ureia ≥6,5/8/10/25: 2/3/4/6 pontos. Hb masculina <13/<12/<10: 1/3/6; feminina <12/<10: 1/6. PAS <110/<100/<90: 1/2/3. Pulso ≥100 e melena: 1 cada; síncope, doença hepática e IC: 2 cada."
      thresholds := "Total 0–23; ≤1 muito baixo; >1 fora dessa faixa. Severidade visual ≥12 alta, sem novo limiar de conduta."
      interpretation := "≤1 pode apoiar manejo ambulatorial se o paciente estiver estável e sem outro motivo de internação."
      limitations := "Ressuscitação, choque, sangramento maciço, anticoagulação e cirrose prevalecem. Os fatores publicados pelo UK Renal Registry têm precisão limitada. A pontuação usa o valor convertido antes do arredondamento de exibição."
      inputs := #[
        { label := "Ureia/BUN", unit := "BUN mg/dL, ureia mg/dL ou ureia mmol/L", notes := some "Unidade obrigatória" },
        { label := "Hemoglobina e sexo", unit := "g/dL; masculino/feminino" },
        { label := "PAS e pulso", unit := "mmHg; bpm" },
        { label := "Melena, síncope, doença hepática e IC", unit := "sim/não" }
      ]
      sources := #[
        { id := "ukrr-urea"
          reference := .evidence "ukrr-units" (some "UK Renal Registry. 18th Annual Report, Appendix J, Laboratory Conversion Factors (2016).") none
          role := "definition"
          supports := #["inputs", "calculation"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "As linhas Urea e Urea nitrogen publicam 6,0 e 2,8 mg/dL por mmol/L, respectivamente." },
        { id := "nice-tabela9"
          reference := .publicContext "NICE CG141. Acute upper gastrointestinal bleeding, diretriz integral, tabela 9." (some "https://www.nice.org.uk/guidance/cg141/resources/full-guideline-pdf-186534541")
          role := "definition"
          supports := #["inputs", "calculation", "thresholds"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidas as bandas da ureia em mmol/L, hemoglobina por sexo, pressão sistólica e os demais pontos de admissão. As equivalências entre unidades são aproximações identificadas no cálculo." },
        { id := "blatchford2000"
          reference := .publicContext "Blatchford O, et al. Lancet. 2000;356:1318–1321." (some "https://pubmed.ncbi.nlm.nih.gov/11073021/")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Resumo primário conferido: população, entradas e desfecho de necessidade de tratamento. Tabela integral de pesos/conversões não foi acessada." },
        { id := "barkun2019"
          reference := .publicContext "Barkun AN, et al. International Consensus Group. Ann Intern Med. 2019;171:805–822." (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC7233308/")
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Trechos primários indexados da Tabela 1, recomendaçõesA2 a/A2 b, conferidos: GBS≤1 para muito baixo risco e recomendação contra AIMS65 para seleção de alta." }
      ]
      correspondence :=
        { status := "matched"
          summary := "A grade pré-endoscópica foi comparada com a Tabela 9 do NICE. O limiar 0–1 para muito baixo risco corresponde à validação de Stanley e ao consenso internacional." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Glasgow-Blatchford (GBS)"
    category := "thrombosis-bleeding"
    description := "Glasgow-Blatchford Score pre-endoscópico para risco e disposição em sangramento digestivo alto"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "UK Renal Registry. 18th Annual Report, Appendix J: Laboratory Conversion Factors. Nephron 132(Suppl 1):363–364, 2016. DOI 10.1159/000444836.",
      "Blatchford O, et al. Lancet. 2000;356(9238):1318-1321, Table 1. DOI: 10.1016/S0140-6736(00)02816-6",
      "Stanley AJ, et al. BMJ. 2017;356:i6432. DOI: 10.1136/bmj.i6432",
      "Laine L, et al. Am J Gastroenterol. 2021;116(5):899-917. DOI: 10.14309/ajg.0000000000001245",
      "Gralnek IM, et al. ESGE Guideline Update on peptic ulcer bleeding. Endoscopy. 2026;58(8):899-924. DOI: 10.1055/a-2863-8314",
      "NICE CG141. Acute upper gastrointestinal bleeding: full guideline, Table 9."
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true),
      ("bun", .obj #[("oneOf", .arr (labUnits.map fun unit => Schema.object #[
        ("value", unit.range.schema),
        ("unit", Schema.stringEnum #[unit.key])
      ]))]),
      ("hemoglobin", hemoglobinRange.schema),
      ("sex", Schema.stringEnum #["male", "female"]),
      ("systolicBloodPressure", systolicRange.schema),
      ("pulse", pulseRange.schema),
      ("melena", Schema.boolean),
      ("syncope", Schema.boolean),
      ("hepaticDisease", Schema.boolean),
      ("cardiacFailure", Schema.boolean)
    ]
    resultSchemaJson := Schema.object #[
      ("score", (NumberRange.fromNats 0 23).schema true),
      ("riskBand", Schema.stringEnum #["very-low", "higher-risk"]),
      ("components", Schema.object #[
        ("bun", (NumberRange.fromNats 0 6).schema true),
        ("hemoglobin", (NumberRange.fromNats 0 6).schema true),
        ("systolicBloodPressure", (NumberRange.fromNats 0 3).schema true),
        ("pulse", (NumberRange.fromNats 0 1).schema true),
        ("melena", (NumberRange.fromNats 0 1).schema true),
        ("syncope", (NumberRange.fromNats 0 2).schema true),
        ("hepaticDisease", (NumberRange.fromNats 0 2).schema true),
        ("cardiacFailure", (NumberRange.fromNats 0 2).schema true)
      ]),
      ("bunUreaMmolL", (NumberRange.fromNats 0 150).schema),
      ("interpretation", ClinicalInterpretation.schema)
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.GlasgowBlatchford
