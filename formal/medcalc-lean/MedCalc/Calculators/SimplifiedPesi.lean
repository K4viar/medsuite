module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.SimplifiedPesi

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "pesi-simplificado-gravidade-do-tep"
def clinicalVersion := "1.1.0"

private def ageRange := NumberRange.fromNats 18 120
private def heartRateRange := NumberRange.fromNats 20 260
private def bloodPressureRange := NumberRange.fromNats 40 300
private def oxygenRange := NumberRange.fromNats 30 100

structure Input where
  ageYears : Nat
  cancer : Bool
  chronicCardiopulmonaryDisease : Bool
  heartRate : JsonNum
  systolicBp : JsonNum
  oxygenSaturationPercent : JsonNum

structure Criteria where
  olderAge : Bool
  cancer : Bool
  chronicCardiopulmonaryDisease : Bool
  tachycardia : Bool
  lowBloodPressure : Bool
  lowOxygen : Bool

def parseInput (json : Value) : Option Input := do
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let cancer ← json.getBool? "cancer"
  let chronicCardiopulmonaryDisease ← json.getBool? "chronicCardiopulmonaryDisease"
  let heartRate ← heartRateRange.read json "heartRate"
  let systolicBp ← bloodPressureRange.read json "systolicBp"
  let oxygenSaturationPercent ← oxygenRange.read json "oxygenSaturationPercent"
  return ⟨age.toNat, cancer, chronicCardiopulmonaryDisease, heartRate, systolicBp, oxygenSaturationPercent⟩

def flags (input : Input) : Criteria :=
  { olderAge := decide (input.ageYears > 80)
    cancer := input.cancer
    chronicCardiopulmonaryDisease := input.chronicCardiopulmonaryDisease
    tachycardia := (ExactRat.ofNat 110).le (ExactRat.ofJsonNum input.heartRate)
    lowBloodPressure := (ExactRat.ofJsonNum input.systolicBp).lt (ExactRat.ofNat 100)
    lowOxygen := (ExactRat.ofJsonNum input.oxygenSaturationPercent).lt (ExactRat.ofNat 90) }

def Criteria.score (criteria : Criteria) : Nat :=
  criteria.olderAge.toNat + criteria.cancer.toNat + criteria.chronicCardiopulmonaryDisease.toNat +
  criteria.tachycardia.toNat + criteria.lowBloodPressure.toNat + criteria.lowOxygen.toNat

def isLowRisk (criteria : Criteria) : Bool :=
  criteria.score == 0

private def row (label value : String) (isPresent : Bool) : BreakdownItem :=
  { label, value := .str value, points := some (JsonNum.ofNat isPresent.toNat) }

def calculate (input : Input) : SimpleClinicalResult :=
  let criteria := flags input
  let score := criteria.score
  let low := isLowRisk criteria
  { title := "PESI simplificado"
    value := .num (JsonNum.ofNat score)
    unit := some "pontos"
    tone := if low then .info else .danger
    metrics := some #[{ label := "Estrato", value := .str (if low then "baixo risco (0)" else "maior risco (≥1)") }]
    breakdown := some #[
      row "Idade >80 anos" s!"{input.ageYears} anos" criteria.olderAge,
      row "História de câncer" (if input.cancer then "sim" else "não") criteria.cancer,
      row "História de insuficiência cardíaca ou doença pulmonar crônica"
        (if input.chronicCardiopulmonaryDisease then "sim" else "não") criteria.chronicCardiopulmonaryDisease,
      row "FC ≥110 bpm" s!"{input.heartRate.toString} bpm" criteria.tachycardia,
      row "PAS <100 mmHg" s!"{input.systolicBp.toString} mmHg" criteria.lowBloodPressure,
      row "SpO₂ <90%" s!"{input.oxygenSaturationPercent.toString}%" criteria.lowOxygen
    ]
    interpretation :=
      { severity := if low then .low else .high
        summary := if low then "PESI simplificado 0: baixo risco pelo escore."
          else "PESI simplificado ≥1: maior risco pelo escore."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use com estabilidade hemodinâmica, disfunção ventricular, biomarcadores, risco de sangramento e viabilidade de seguimento."
        ]
        warnings := #[
          { level := .info
            message := "A diretriz AHA/ACC 2026 integra PESI/sPESI a estabilidade hemodinâmica e respiratória, disfunção de VD, biomarcadores e contexto social; escore baixo isolado não define manejo ambulatorial." }
        ] }
    extraFields := #[("score", Value.ofNat score), ("isLowRisk", .bool low)] }

theorem score_le_six (criteria : Criteria) : criteria.score ≤ 6 := by
  cases criteria with
  | mk a c d t p o => cases a <;> cases c <;> cases d <;> cases t <;> cases p <;> cases o <;> decide

theorem low_risk_iff_no_criteria (criteria : Criteria) :
    isLowRisk criteria = true ↔ criteria.olderAge = false ∧ criteria.cancer = false ∧
      criteria.chronicCardiopulmonaryDisease = false ∧ criteria.tachycardia = false ∧
      criteria.lowBloodPressure = false ∧ criteria.lowOxygen = false := by
  cases criteria with
  | mk a c d t p o => cases a <;> cases c <;> cases d <;> cases t <;> cases p <;> cases o <;> decide

theorem source_cutoffs (input : Input) :
    ((flags input).olderAge = true ↔ 80 < input.ageYears) ∧
    ((flags input).tachycardia = true ↔ (ExactRat.ofNat 110).leProp (ExactRat.ofJsonNum input.heartRate)) ∧
    ((flags input).lowBloodPressure = true ↔ (ExactRat.ofJsonNum input.systolicBp).ltProp (ExactRat.ofNat 100)) ∧
    ((flags input).lowOxygen = true ↔ (ExactRat.ofJsonNum input.oxygenSaturationPercent).ltProp (ExactRat.ofNat 90)) := by
  simp [flags, ExactRat.lt_iff_ltProp, ExactRat.le_iff_leProp]

theorem no_outpatient_decision_from_score (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_six", "low_risk_iff_no_positive_criteria", "jimenez_numeric_cutoffs",
      "no_outpatient_decision_from_score_alone"]
    unverifiedScope := #["Measurement of clinical variables, cohort mortality calibration, and clinical wording are outside these proofs."] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe os seis critérios do PESI simplificado."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Jiménez D, et al. Arch Intern Med. 2010;170(15):1383-1389. DOI: 10.1001/archinternmed.2010.199"
        url := "https://doi.org/10.1001/archinternmed.2010.199"
        version := "2010" },
      { id := "ref-2"
        citation := "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism. DOI: 10.1016/j.jacc.2025.11.005"
        url := "https://doi.org/10.1016/j.jacc.2025.11.005"
        version := "2026" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: PESI simplificado. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/pesi-simplificado-gravidade-do-tep.md", sha256 := "48f5adfdfa523b93d550da6181f280dbe6456f9e0eba7de8f28b3bcf8c7ada2a" } }
    ]
    claims := #[
      { id := "six-items"
        kind := .formula
        statement := "sPESI soma seis indicadores: idade >80, câncer, doença cardiopulmonar, FC ≥110, PAS <100 e saturação <90%."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 1, incluindo nota sobre doença cardiopulmonar" }, { sourceId := "ref-2", locator := "Tabela 6" }]
        declarations := #["MedCalc.Calculators.SimplifiedPesi.flags", "MedCalc.Calculators.SimplifiedPesi.Criteria.score"]
        theorems := #["MedCalc.Calculators.SimplifiedPesi.score_le_six", "MedCalc.Calculators.SimplifiedPesi.source_cutoffs"]
        support := .sourceVerified
        notes := "A Tabela 1 de Jiménez e a Tabela 6 AHA/ACC conferem um ponto para cada um dos seis itens. A nota da Tabela 1 agrupa insuficiência cardíaca e doença pulmonar crônica em um único item." },
      { id := "risk-split"
        kind := .classification
        statement := "Zero critérios define o grupo de menor risco; pelo menos um critério define o outro grupo."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 2, mortalidade em 30 dias por estrato" }, { sourceId := "ref-2", locator := "Tabela 6" }]
        declarations := #["MedCalc.Calculators.SimplifiedPesi.isLowRisk", "MedCalc.Calculators.SimplifiedPesi.calculate"]
        theorems := #["MedCalc.Calculators.SimplifiedPesi.low_risk_iff_no_criteria"]
        support := .sourceVerified
        notes := "A Tabela 2 de Jiménez e a Tabela 6 AHA/ACC separam zero de um ou mais pontos para mortalidade em 30 dias." },
      { id := "pe-domain"
        kind := .domain
        statement := "O modelo é para adultos com embolia pulmonar confirmada e não determina alta ou cuidado ambulatorial isoladamente."
        sources := #[{ sourceId := "ref-1", locator := "População de derivação e validação" }, { sourceId := "ref-2", locator := "Tabela 6 e seções 4.1.1–4.1.3" }]
        declarations := #["MedCalc.Calculators.SimplifiedPesi.parseInput", "MedCalc.Calculators.SimplifiedPesi.calculate"]
        theorems := #["MedCalc.Calculators.SimplifiedPesi.no_outpatient_decision_from_score"]
        support := .sourceVerified
        notes := "Jiménez estudou pacientes com TEP agudo sintomático. As seções 4.1.1–4.1.3 e a Tabela 6 AHA/ACC situam o escore na avaliação clínica e na seleção do local de cuidado." },
      { id := "explicit-input"
        kind := .domain
        statement := "A aplicação exige resposta explícita para cada componente do escore."
        sources := #[{ sourceId := "documentation-1", locator := "Implemented scope" }]
        declarations := #["MedCalc.Calculators.SimplifiedPesi.parseInput"]
        theorems := #["MedCalc.Calculators.SimplifiedPesi.parseInput_rejects_missing_required_field"]
        support := .projectDecision
        notes := "Os seis componentes são necessários para devolver o escore. Dados ausentes ou nulos de câncer, comorbidade, idade e sinais vitais não são convertidos em fatores negativos." }
    ]
    publicDocs := #[
      { toolId := some "pesi-simplificado-gravidade-do-tep"
        method := "sPESI, simplificação binária de seis fatores."
        population := "Adultos com TEP agudo; desfecho de mortalidade em 30 dias."
        variant := "sPESI Jiménez 2010."
        calculation := "Um ponto para idade >80, câncer, doença cardiopulmonar crônica, FC≥110, PAS<100 ou saturação<90%."
        thresholds := "0 baixo risco; ≥1 maior risco."
        interpretation := "Complemento ao prognóstico e à avaliação para tratamento ambulatorial."
        limitations := "Zero não substitui critérios de estabilidade, função de VD, biomarcadores e condições de seguimento."
        inputs := #[
          { label := "Idade", unit := "anos", notes := some "18–120" },
          { label := "Câncer e doença cardiopulmonar crônica", unit := "sim/não" },
          { label := "FC, PAS e saturação", unit := "bpm; mmHg; %" }
        ]
        sources := #[
          { id := "jimenez2010"
            reference := .publicContext "Jiménez D, et al. Arch Intern Med. 2010;170:1383–1389." (some "https://pubmed.ncbi.nlm.nih.gov/20696966/")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo conferido: seis variáveis, desfecho de mortalidade em 30 dias e coortes ambulatoriais. Os pontos de corte de cada variável não aparecem neste resumo." },
          { id := "aha-acc2026"
            reference := .evidence "ref-2" (some "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism.") (some "https://www.jacc.org/doi/10.1016/j.jacc.2025.11.005")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabela 6 e seções 4.1.1–4.1.3 conferidas quanto aos itens, cortes, estratos e condições para manejo ambulatorial." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os seis itens e os estratos 0 e ≥1 conferem com Jiménez e a Tabela 6 da AHA/ACC." } }
    ] }

def requiredInputFields : Array (String × Value) := #[
  ("ageYears", ageRange.schema true),
  ("cancer", Schema.boolean),
  ("chronicCardiopulmonaryDisease", Schema.boolean),
  ("heartRate", heartRateRange.schema),
  ("systolicBp", bloodPressureRange.schema),
  ("oxygenSaturationPercent", oxygenRange.schema)
]

theorem parseInput_rejects_missing_required_field (json : Value) (key : String)
    (required : key ∈ (requiredInputFields.map Prod.fst).toList)
    (missing : json.getField? key = none ∨ json.getField? key = some .null) : parseInput json = none := by
  simp [requiredInputFields] at required
  repeat' rcases required with rfl | required
  all_goals try subst key
  all_goals rcases missing with missing | missing <;>
    simp [parseInput, NumberRange.read, Value.getBool?, Value.getNum?, missing]

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "PESI Simplificado"
    category := "thrombosis-bleeding"
    description := "sPESI para estratificação simplificada de risco em TEP agudo"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Jiménez D, et al. Arch Intern Med. 2010;170(15):1383-1389. DOI: 10.1001/archinternmed.2010.199",
      "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism. DOI: 10.1016/j.jacc.2025.11.005"
    ]
    inputSchemaJson := Schema.object requiredInputFields
    resultSchemaJson := SimpleClinicalResult.schema #[("score", Schema.integer), ("isLowRisk", Schema.boolean)]
    scoreBands := #[
      { key := "low", label := "Baixo risco",
        shortLabel := some "Baixo", min := 0, max := 0, tone := .info },
      { key := "higher", label := "Maior risco",
        shortLabel := some "Maior", min := 1, max := 6, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.SimplifiedPesi
