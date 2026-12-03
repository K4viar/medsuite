module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Khorana

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "khorana-risco-de-tev"
def clinicalVersion := "1.1.0"

private def plateletRange := NumberRange.fromNats 0 2000
private def hemoglobinRange := NumberRange.fromNats 2 25
private def leukocyteRange := NumberRange.fromNats 0 200
private def bmiRange := NumberRange.fromNats 5 80

inductive CancerSite where
  | veryHighRisk | highRisk | other

def CancerSite.key : CancerSite → String
  | .veryHighRisk => "very-high-risk"
  | .highRisk => "high-risk"
  | .other => "other"

def CancerSite.points : CancerSite → Nat
  | .veryHighRisk => 2
  | .highRisk => 1
  | .other => 0

def CancerSite.label : CancerSite → String
  | .veryHighRisk => "Estômago ou pâncreas"
  | .highRisk => "Pulmão, linfoma, ginecológico, bexiga ou testículo"
  | .other => "Outro sítio"

private def cancerSites : Array CancerSite := #[.veryHighRisk, .highRisk, .other]

structure Input where
  cancerSite : CancerSite
  platelets10e9L : JsonNum
  hemoglobinGdl : JsonNum
  usesEsa : Bool
  leukocytes10e9L : JsonNum
  bmi : JsonNum

def parseInput (json : Value) : Option Input := do
  if json.getBool? "isAdult" != some true then none
  else
    let siteKey ← json.getStr? "cancerSite"
    let site ← cancerSites.find? (fun site => site.key == siteKey)
    let platelets ← plateletRange.read json "platelets10e9L"
    let hemoglobin ← hemoglobinRange.read json "hemoglobinGdl"
    let usesEsa ← json.getBool? "usesEsa"
    let leukocytes ← leukocyteRange.read json "leukocytes10e9L"
    let bmi ← bmiRange.read json "bmi"
    return ⟨site, platelets, hemoglobin, usesEsa, leukocytes, bmi⟩

theorem parseInput_requires_adult_confirmation (json : Value)
    (unconfirmedAdult : json.getBool? "isAdult" ≠ some true) :
    parseInput json = none := by
  simp [parseInput, unconfirmedAdult]

def factors (input : Input) : Vector Bool 4 := #v[
  (ExactRat.ofNat 350).le (ExactRat.ofJsonNum input.platelets10e9L),
  (ExactRat.ofJsonNum input.hemoglobinGdl).lt (ExactRat.ofNat 10) || input.usesEsa,
  (ExactRat.ofNat 11).lt (ExactRat.ofJsonNum input.leukocytes10e9L),
  (ExactRat.ofNat 35).le (ExactRat.ofJsonNum input.bmi)
]

def score (input : Input) : Nat := input.cancerSite.points + (factors input).count true

theorem published_site_weights :
    CancerSite.veryHighRisk.points = 2 ∧ CancerSite.highRisk.points = 1 ∧
      CancerSite.other.points = 0 := by decide

theorem score_le_six (input : Input) : score input ≤ 6 := by
  have siteBound : input.cancerSite.points ≤ 2 := by
    cases input.cancerSite <;> decide
  have factorBound : (factors input).count true ≤ 4 := Vector.count_le_size
  exact Nat.add_le_add siteBound factorBound

theorem source_cutoffs (input : Input) :
    ((factors input)[0] = true ↔
      (ExactRat.ofNat 350).leProp (ExactRat.ofJsonNum input.platelets10e9L)) ∧
    ((factors input)[1] = true ↔
      (ExactRat.ofJsonNum input.hemoglobinGdl).ltProp (ExactRat.ofNat 10) ∨ input.usesEsa = true) ∧
    ((factors input)[2] = true ↔
      (ExactRat.ofNat 11).ltProp (ExactRat.ofJsonNum input.leukocytes10e9L)) ∧
    ((factors input)[3] = true ↔
      (ExactRat.ofNat 35).leProp (ExactRat.ofJsonNum input.bmi)) := by
  simp [factors, ExactRat.lt_iff_ltProp, ExactRat.le_iff_leProp]

theorem anemia_and_esa_award_one_point (input : Input) (usesEsa : input.usesEsa = true) :
    (factors input)[1].toNat = 1 := by
  simp [factors, usesEsa]

inductive RiskBand where
  | low | intermediate | high
  deriving DecidableEq

def classify (points : Nat) : RiskBand :=
  if points = 0 then .low
  else if points ≤ 2 then .intermediate
  else .high

def RiskBand.key : RiskBand → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "baixo risco"
  | .intermediate => "risco intermediário"
  | .high => "alto risco"

def RiskBand.tone : RiskBand → Tone
  | .low => .info
  | .intermediate => .warning
  | .high => .danger

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .intermediate => .moderate
  | .high => .high

theorem original_risk_bands (points : Nat) :
    (classify points = .low ↔ points = 0) ∧
    (classify points = .intermediate ↔ 1 ≤ points ∧ points ≤ 2) ∧
    (classify points = .high ↔ 3 ≤ points) := by
  unfold classify
  split <;> (try split) <;> (simp_all <;> omega)

def ascoProphylaxisNote :=
  "A faixa prognóstica original é preservada. Pela ASCO, Khorana ≥2 é limiar para considerar tromboprofilaxia ambulatorial após avaliar risco de sangramento, contraindicações e interações medicamentosas."

def recommendations (points : Nat) : Array String :=
  let guidance := "Use como apoio à decisão sobre profilaxia farmacológica em pacientes oncológicos ambulatoriais, considerando sangramento, fármacos e diretrizes locais."
  if 2 ≤ points then #[guidance, ascoProphylaxisNote] else #[guidance]

theorem asco_note_iff (points : Nat) :
    (recommendations points)[1]? = some ascoProphylaxisNote ↔ 2 ≤ points := by
  by_cases threshold : 2 ≤ points <;> simp [recommendations, threshold]

theorem score_two_has_asco_note_and_intermediate_risk :
    classify 2 = .intermediate ∧ (recommendations 2)[1]? = some ascoProphylaxisNote :=
  ⟨rfl, rfl⟩

private def row (label value : String) (points : Nat) : BreakdownItem :=
  { label, value := .str value, points := some (JsonNum.ofNat points) }

def calculate (input : Input) : SimpleClinicalResult :=
  let present := factors input
  let site := input.cancerSite
  let points := score input
  let risk := classify points
  { title := "Khorana"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := risk.tone
    metrics := some #[{ label := "Estrato", value := .str risk.label }]
    breakdown := some #[
      row "Sítio do câncer" site.label site.points,
      row "Plaquetas ≥350 x10^9/L" s!"{formatInputNumber input.platelets10e9L} x10^9/L" present[0].toNat,
      row "Hemoglobina <10 g/dL ou ESA"
        (if input.usesEsa then "ESA em uso" else s!"{formatInputNumber input.hemoglobinGdl} g/dL") present[1].toNat,
      row "Leucócitos >11 x10^9/L" s!"{formatInputNumber input.leukocytes10e9L} x10^9/L" present[2].toNat,
      row "IMC ≥35 kg/m²" s!"{formatInputNumber input.bmi} kg/m²" present[3].toNat
    ]
    interpretation :=
      { severity := risk.severity
        summary := s!"Khorana {points}: {risk.label} de TEV associado ao câncer em quimioterapia ambulatorial."
        recommendationLevel := .notApplicable
        recommendations := recommendations points
        warnings := #[
          { level := .info
            message := "O escore foi derivado para pacientes com câncer iniciando quimioterapia; não substitui avaliação individual de trombose e sangramento." }
        ] }
    extraFields := #[("score", Value.ofNat points), ("riskBand", .str risk.key)] }

theorem score_never_assigns_prophylaxis (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "requires_explicit_adult_confirmation",
      "weighted_score_bound_at_six",
      "original_lab_and_bmi_cutoffs",
      "anemia_and_esa_share_one_point",
      "original_prognostic_bands",
      "separate_asco_consideration_note_at_two",
      "no_direct_prophylaxis_recommendation"
    ]
    unverifiedScope := #[
      "The caller confirms ambulatory chemotherapy, tumor-site grouping, and baseline measures. The original cohort excluded acute leukemia, pregnancy or lactation, active infection requiring treatment, and prior stem-cell transplant.",
      "The original high-risk band begins at three points. ASCO consideration at two points depends on bleeding risk, interactions, and clinical evaluation."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe sítio do câncer, hemograma, ESA e IMC para calcular."

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Khorana AA, et al. Blood. 2008;111(10):4902-4907, Table 3. DOI: 10.1182/blood-2007-10-116327"
      url := "https://doi.org/10.1182/blood-2007-10-116327"
      version := "Ano(s) explicitado(s) na referência: 2008, 2007" },
    { id := "reference-2"
      citation := "Key NS, et al. J Clin Oncol. 2023;41(16):3063-3071, Recommendation 2.2. DOI: 10.1200/JCO.23.00294"
      url := "https://doi.org/10.1200/JCO.23.00294"
      version := "Ano(s) explicitado(s) na referência: 2023" },
    { id := "documentation-1"
      citation := "Registro interno MedCalc: Escore de Khorana (risco de TEV). Não equivale a conferência independente das fontes citadas."
      url := ""
      version := "Nota interna do repositório (integridade conferida por SHA-256)"
      artifact := some { path := "docs/clinical-references/medcalc/references/khorana-risco-de-tev.md", sha256 := "10bfb2d40c5dc22dbba65b87febb747c3bfebab3445f8f04ec6d56afa8f88648" } }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Khorana combina sítio tumoral, plaquetas ≥350×10⁹/L, Hb <10 g/dL ou estimulante de eritropoiese, leucócitos >11×10⁹/L e IMC ≥35; anemia e estimulante pontuam uma só vez."
      sources := #[{ sourceId := "reference-1", locator := "Tabela 3" }]
      declarations := #["MedCalc.Calculators.Khorana.CancerSite.points", "MedCalc.Calculators.Khorana.factors", "MedCalc.Calculators.Khorana.score"]
      theorems := #["MedCalc.Calculators.Khorana.published_site_weights", "MedCalc.Calculators.Khorana.score_le_six", "MedCalc.Calculators.Khorana.source_cutoffs", "MedCalc.Calculators.Khorana.anemia_and_esa_award_one_point"]
      support := .sourceVerified
      notes := "A Tabela 3 confirma os sítios e pesos, os quatro cortes e o ponto único de hemoglobina ou estimulante. As medidas correspondem ao período pré-quimioterapia." },
    { id := "classification-2"
      kind := .classification
      statement := "As faixas originais são 0, 1–2 e ≥3. O limiar ASCO ≥2 é uma consideração separada para profilaxia, condicionada a sangramento, contraindicações e interações."
      sources := #[{ sourceId := "reference-1", locator := "Tabela 3 e resultados por estrato" }, { sourceId := "reference-2", locator := "Tabela 1, recomendação 2.2, p. 3067" }]
      declarations := #["MedCalc.Calculators.Khorana.classify", "MedCalc.Calculators.Khorana.ascoProphylaxisNote", "MedCalc.Calculators.Khorana.recommendations"]
      theorems := #["MedCalc.Calculators.Khorana.original_risk_bands", "MedCalc.Calculators.Khorana.asco_note_iff", "MedCalc.Calculators.Khorana.score_two_has_asco_note_and_intermediate_risk", "MedCalc.Calculators.Khorana.score_never_assigns_prophylaxis"]
      support := .sourceVerified
      notes := "A Tabela 3 confirma as faixas prognósticas. A Tabela 1 da ASCO 2023, recomendação 2.2, confirma ≥2 antes de novo esquema sistêmico, condicionado à ausência de fatores significativos de sangramento e de interações. A atualização de 2023 revisou cirurgia e tratamento de TEV." },
    { id := "explicit-input"
      kind := .domain
      statement := "A aplicação exige resposta explícita para cada componente do escore."
      sources := #[{ sourceId := "documentation-1", locator := "Implemented scope" }]
      declarations := #["MedCalc.Calculators.Khorana.parseInput"]
      theorems := #["MedCalc.Calculators.Khorana.parseInput_rejects_missing_required_field", "MedCalc.Calculators.Khorana.parseInput_requires_adult_confirmation"]
      support := .projectDecision
      notes := "O esquema exige os sete campos e confirmação explícita de idade adulta. Hemoglobina e uso de estimulador de eritropoiese compartilham um ponto, mas o cálculo completo requer ambas as entradas." }
  ]
  publicDocs := #[
    { toolId := some "khorana-risco-de-tev"
      method := "Escore de risco de TEV em câncer antes da quimioterapia."
      population := "Adultos ambulatoriais iniciando quimioterapia sistêmica."
      variant := "Khorana original 2008; nota terapêutica atribuída à ASCO é separada e não recalibra faixas."
      calculation := "Estômago/pâncreas 2; pulmão/linfoma/ginecológico/bexiga/testículo 1; outros 0. +1 plaquetas≥350, Hb<10 ou ESA, leucócitos>11, IMC≥35."
      thresholds := "0 baixo; 1–2 intermediário; ≥3 alto. Código expõe separadamente consideração de profilaxia em ≥2."
      interpretation := "Faixa prognóstica original não é sinônimo do limiar terapêutico."
      limitations := "Conferir esquema, temporalidade dos exames, sangramento e interações. Não generalizar a leucemia aguda, transplante ou todo câncer internado."
      inputs := #[
        { label := "Adulto e uso de estimulante de eritropoiese", unit := "confirmação; sim/não" },
        { label := "Sítio tumoral", unit := "categoria" },
        { label := "Plaquetas e leucócitos", unit := "10⁹/L" },
        { label := "Hemoglobina e IMC", unit := "g/dL; kg/m²" }
      ]
      sources := #[
        { id := "khorana2008"
          reference := .publicContext "Khorana AA, et al. Blood. 2008;111:4902–4907." (some "https://ashpublications.org/blood/article/111/10/4902/24209/Development-and-validation-of-a-predictive-model")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Tabela 3 e resultados conferidos no texto integral, incluindo sítios, pesos, cortes pré-quimioterapia, ponto único para anemia ou estimulante e faixas 0, 1–2 e ≥3." },
        { id := "asco2023"
          reference := .evidence "reference-2" (some "Key NS, et al. ASCO Guideline Update. J Clin Oncol. 2023;41:3063–3071.") (some "https://ascopubs.org/doi/pdfdirect/10.1200/JCO.23.00294?role=tab")
          role := "context"
          supports := #["interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-02"
          checkNote := "Tabela 1, recomendação 2.2, p. 3067, conferida. Khorana ≥2 antes de novo esquema de quimioterapia sistêmica permite considerar profilaxia na ausência de fatores significativos de sangramento e de interações." }
      ]
      correspondence :=
        { status := "matched"
          summary := "A pontuação e as faixas conferem com a Tabela 3. A nota de profilaxia em ≥2 corresponde ao limiar ambulatorial da recomendação 2.2." } }
  ] }

def requiredInputFields : Array (String × Value) := #[
  ("isAdult", .obj #[("type", .str "boolean"), ("const", .bool true)]),
  ("cancerSite", Schema.stringEnum (cancerSites.map CancerSite.key)),
  ("platelets10e9L", plateletRange.schema),
  ("hemoglobinGdl", hemoglobinRange.schema),
  ("usesEsa", Schema.boolean),
  ("leukocytes10e9L", leukocyteRange.schema),
  ("bmi", bmiRange.schema)
]

theorem parseInput_rejects_missing_required_field (json : Value) (key : String)
    (required : key ∈ (requiredInputFields.map Prod.fst).toList)
    (missing : json.getField? key = none ∨ json.getField? key = some .null) : parseInput json = none := by
  simp [requiredInputFields] at required
  repeat' rcases required with rfl | required
  all_goals try subst key
  all_goals rcases missing with missing | missing <;>
    simp [parseInput, NumberRange.read, Value.getBool?, Value.getNum?, Value.getStr?, missing]

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.low, .intermediate, .high]
  let scoreSchema := (NumberRange.fromNats 0 6).schema true
  { id := calculatorId
    name := "Escore de Khorana (Risco de TEV)"
    category := "thrombosis-bleeding"
    description := "Estratifica risco de tromboembolismo venoso em câncer ambulatorial iniciando quimioterapia"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Khorana AA, et al. Blood. 2008;111(10):4902-4907, Table 3. DOI: 10.1182/blood-2007-10-116327",
      "Key NS, et al. J Clin Oncol. 2023;41(16):3063-3071, Recommendation 2.2. DOI: 10.1200/JCO.23.00294"
    ]
    inputSchemaJson := Schema.object requiredInputFields
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("riskBand", Schema.stringEnum (bands.map RiskBand.key))
    ] scoreSchema
    scoreBands := #[
      { key := RiskBand.low.key, label := RiskBand.low.label,
        shortLabel := some "Baixo", min := 0, max := 0, tone := RiskBand.low.tone },
      { key := RiskBand.intermediate.key, label := RiskBand.intermediate.label,
        shortLabel := some "Interm.", min := 1, max := 2, tone := RiskBand.intermediate.tone },
      { key := RiskBand.high.key, label := RiskBand.high.label,
        shortLabel := some "Alto", min := 3, max := 6, tone := RiskBand.high.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Khorana
