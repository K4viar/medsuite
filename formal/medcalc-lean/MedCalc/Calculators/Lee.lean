module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Lee

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "lee"
def clinicalVersion : String := "1.1.1"

structure Input where
  hasHighRiskSurgery : Bool
  hasIschemicHeartDisease : Bool
  hasCongestiveHeartFailure : Bool
  hasCerebrovascularDisease : Bool
  hasInsulinTherapyForDiabetes : Bool
  hasCreatinineGreaterThan2MgDl : Bool

def parseInput (json : Value) : Option Input := do
  return {
    hasHighRiskSurgery := ← json.getBool? "hasHighRiskSurgery"
    hasIschemicHeartDisease := ← json.getBool? "hasIschemicHeartDisease"
    hasCongestiveHeartFailure := ← json.getBool? "hasCongestiveHeartFailure"
    hasCerebrovascularDisease := ← json.getBool? "hasCerebrovascularDisease"
    hasInsulinTherapyForDiabetes := ← json.getBool? "hasInsulinTherapyForDiabetes"
    hasCreatinineGreaterThan2MgDl := ← json.getBool? "hasCreatinineGreaterThan2MgDl" }

def score (input : Input) : Nat :=
  input.hasHighRiskSurgery.toNat + input.hasIschemicHeartDisease.toNat +
    input.hasCongestiveHeartFailure.toNat + input.hasCerebrovascularDisease.toNat +
    input.hasInsulinTherapyForDiabetes.toNat + input.hasCreatinineGreaterThan2MgDl.toNat

inductive RiskClass where
  | i | ii | iii | iv
  deriving DecidableEq

def RiskClass.code : RiskClass → String
  | .i => "I"
  | .ii => "II"
  | .iii => "III"
  | .iv => "IV"

def RiskClass.rateTenths : RiskClass → Nat
  | .i => 4
  | .ii => 9
  | .iii => 66
  | .iv => 110

def RiskClass.riskPercent (risk : RiskClass) : JsonNum := JsonNum.ofScaled (Int.ofNat risk.rateTenths) 1

def RiskClass.tone : RiskClass → Tone
  | .i => .success
  | .ii => .info
  | .iii => .warning
  | .iv => .danger

def RiskClass.severity : RiskClass → Severity
  | .i | .ii => .low
  | .iii => .moderate
  | .iv => .high

def classify : Nat → RiskClass
  | 0 => .i
  | 1 => .ii
  | 2 => .iii
  | _ => .iv

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let risk := classify total
  let percent := risk.riskPercent
  let row (label : String) (present : Bool) : BreakdownItem :=
    { label, value := .str (if present then "sim" else "não"), points := some (JsonNum.ofNat present.toNat) }
  { title := "Lee RCRI"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := risk.tone
    metrics := some #[{ label := "Complicação cardíaca maior (validação original)", value := .num percent, unit := some "%" }]
    breakdown := some #[
      row "Cirurgia de alto risco" input.hasHighRiskSurgery,
      row "Doença cardíaca isquêmica" input.hasIschemicHeartDisease,
      row "Insuficiência cardíaca" input.hasCongestiveHeartFailure,
      row "Doença cerebrovascular" input.hasCerebrovascularDisease,
      row "Diabetes em uso de insulina" input.hasInsulinTherapyForDiabetes,
      row "Creatinina >2,0 mg/dL" input.hasCreatinineGreaterThan2MgDl
    ]
    interpretation :=
      { severity := risk.severity
        summary := s!"RCRI de Lee classe {risk.code}; complicação cardíaca maior ~{percent.toString}% na validação original."
        recommendationLevel := .consider
        recommendations := #[
          "Integre com urgência cirúrgica, capacidade funcional, risco do procedimento, condições cardíacas ativas e diretrizes perioperatórias atuais."
        ]
        warnings := #[
          { level := .info
            message := "O RCRI original foi derivado em adultos ≥50 anos submetidos a cirurgia não cardíaca maior, eletiva e não urgente; não substitui avaliação perioperatória individualizada." },
          { level := .info
            message := "O desfecho original incluiu IAM, edema pulmonar, fibrilação ventricular/parada cardíaca primária e bloqueio atrioventricular completo. Mortes cardíacas durante a internação foram relatadas separadamente. A porcentagem exibida vem da validação de 1999. Estimativas de MACE em 30 dias usam outro desfecho." },
          { level := .info
            message := "A SBC 2024 usa as classes I–II como baixo, III como intermediário e IV como alto sem fixar valores absolutos; ESC 2022 apresenta estimativas atualizadas de 4/6/10/15% para outro endpoint. Não combine essas tabelas." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("riskClass", .str risk.code),
      ("majorCardiacComplicationRiskPercent", .num percent)] }

theorem score_le_six (input : Input) : score input ≤ 6 := by
  cases input with
  | mk surgery ischemic failure stroke insulin renal =>
    cases surgery <;> cases ischemic <;> cases failure <;> cases stroke <;> cases insulin <;> cases renal <;> decide

theorem zero_iff_no_predictors (input : Input) :
    score input = 0 ↔ input.hasHighRiskSurgery = false ∧ input.hasIschemicHeartDisease = false ∧
      input.hasCongestiveHeartFailure = false ∧ input.hasCerebrovascularDisease = false ∧
      input.hasInsulinTherapyForDiabetes = false ∧ input.hasCreatinineGreaterThan2MgDl = false := by
  cases input with
  | mk surgery ischemic failure stroke insulin renal =>
    cases surgery <;> cases ischemic <;> cases failure <;> cases stroke <;> cases insulin <;> cases renal <;> decide

theorem original_validation_table (total : Nat) :
    (total = 0 → classify total = .i ∧ (classify total).rateTenths = 4) ∧
    (total = 1 → classify total = .ii ∧ (classify total).rateTenths = 9) ∧
    (total = 2 → classify total = .iii ∧ (classify total).rateTenths = 66) ∧
    (3 ≤ total → classify total = .iv ∧ (classify total).rateTenths = 110) := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · rintro rfl
    decide
  · rintro rfl
    decide
  · rintro rfl
    decide
  · intro high
    obtain ⟨extra, rfl⟩ : ∃ extra, total = extra + 3 := ⟨total - 3, by omega⟩
    exact ⟨rfl, rfl⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["score_at_most_six", "zero_requires_no_predictors", "lee_1999_validation_class_and_rate_table"]
    unverifiedScope := #[
      "This score preserves the original inpatient calibration, distinct from contemporary 30-day estimates. Predictor assessment, clinical wording and individual prognosis are outside the proofs.",
      "The 1999 Methods define the original endpoint. Table 2 reports inpatient cardiac deaths separately from this composite."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe todos os preditores do RCRI de Lee."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Lee TH, et al. Circulation. 1999;100(10):1043-1049. DOI: 10.1161/01.CIR.100.10.1043."
      url := "https://www.ahajournals.org/doi/pdf/10.1161/01.CIR.100.10.1043"
      version := "Lee et al., 1999" },
    { id := "reference-2"
      citation := "Gualandro DM, et al. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590."
      url := "https://www.scielo.br/j/abc/a/NPrb8bhPV5J7bMDcqKT3SQr/?format=pdf&lang=en"
      version := "SBC, 2024" },
    { id := "reference-3"
      citation := "Thompson A, et al. Circulation. 2024. DOI: 10.1161/CIR.0000000000001285."
      url := "https://doi.org/10.1161/CIR.0000000000001285"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-4"
      citation := "Halvorsen S, et al. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270."
      url := "https://doi.org/10.1093/eurheartj/ehac270"
      version := "Ano(s) explicitado(s) na referência: 2022" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "RCRI original atribui um ponto a cada um dos seis preditores, incluindo creatinina estritamente >2 mg/dL e diabetes em uso de insulina."
      sources := #[{ sourceId := "reference-1", locator := "Lee et al., Methods e Results, seis preditores no índice revisado" }, { sourceId := "reference-2", locator := "SBC 2024, Tabela 4 e Figura central, seis variáveis do RCRI e respectivos cortes" }]
      declarations := #["MedCalc.Calculators.Lee.parseInput", "MedCalc.Calculators.Lee.score"]
      theorems := #["MedCalc.Calculators.Lee.score_le_six", "MedCalc.Calculators.Lee.zero_iff_no_predictors"]
      support := .sourceVerified
      notes := "Cada fator contribui um ponto. A Tabela 4 distingue creatinina >2,0 mg/dL, diabetes tratada com insulina e os procedimentos definidos como de alto risco pelo modelo." },
    { id := "classification-2"
      kind := .classification
      statement := "As classes 0, 1, 2 e ≥3 conservam as taxas da validação original: 0,4%, 0,9%, 6,6% e 11%; não se misturam ao desfecho e calibração contemporâneos de outras diretrizes."
      sources := #[{ sourceId := "reference-1", locator := "Lee et al., Tabela 5 e texto da validação: 17 eventos em 258 pacientes de classe III (6,6%)" }, { sourceId := "reference-2", locator := "SBC 2024, seção 2.1.4, tabela histórica arredondada e calibrações contemporâneas" }]
      declarations := #["MedCalc.Calculators.Lee.classify", "MedCalc.Calculators.Lee.RiskClass.rateTenths", "MedCalc.Calculators.Lee.calculate"]
      theorems := #["MedCalc.Calculators.Lee.original_validation_table"]
      support := .sourceVerified
      notes := "O resumo arredonda a classe III a 7%; a Tabela 5 da publicação informa 6,6% (17/258). A sequência de validação é 0,4, 0,9, 6,6 e 11,0%, para complicações cardíacas maiores." }
  ]
  publicDocs := #[
    { toolId := some "lee"
      method := "RCRI/Lee original de seis preditores iguais para complicações cardíacas maiores em cirurgia não cardíaca maior."
      population := "Derivado em adultos ≥50 anos submetidos a cirurgia eletiva, não urgente, não cardíaca maior."
      variant := "RCRI original, percentuais da coorte de validação, mantendo 6,6% para classe III conforme tabela auditada."
      calculation := "1 ponto por preditor; total 0–6."
      thresholds := "0 classe I ~0,4%; 1 classe II ~0,9%; 2 classe III ~6,6% no runtime (artigo arredonda a 7% no abstract); ≥3 classe IV ~11%, todos da validação original."
      interpretation := "Usar com urgência, risco do procedimento, capacidade funcional e condições cardiovasculares ativas. SBC 2024 usa classes de forma semiquantitativa; não misturar percentuais contemporâneos de endpoint diferente."
      limitations := "O desfecho original agrupou infarto, edema pulmonar, fibrilação ventricular ou parada cardíaca primária e bloqueio cardíaco completo. Mortes cardíacas foram relatadas separadamente. A calibração de 1999 pode subestimar risco em cirurgia vascular."
      inputs := #[
        { label := "Cirurgia de alto risco", unit := "Sim/Não" },
        { label := "Doença isquêmica", unit := "Sim/Não" },
        { label := "Insuficiência cardíaca", unit := "Sim/Não" },
        { label := "Doença cerebrovascular", unit := "Sim/Não" },
        { label := "Diabetes em uso de insulina", unit := "Sim/Não" },
        { label := "Creatinina >2,0 mg/dL", unit := "Sim/Não" }
      ]
      sources := #[
        { id := "lee1999"
          reference := .publicContext "Lee TH, et al. Derivation and prospective validation of a simple index for prediction of cardiac risk. Circulation. 1999;100:1043–1049." (some "https://pubmed.ncbi.nlm.nih.gov/10477528/")
          role := "definition"
          supports := #["method", "population", "inputs", "calculation", "thresholds", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-01"
          checkNote := "Seis preditores e coorte ≥50 anos conferidos; validação original 0,4/0,9/~7/11% por 0/1/2/≥3 fatores." },
        { id := "sbc2024"
          reference := .publicContext "Sociedade Brasileira de Cardiologia. Diretriz de Avaliação Cardiovascular Perioperatória 2024." (some "https://www.scielo.br/j/abc/a/NPrb8bhPV5J7bMDcqKT3SQr/")
          role := "context"
          supports := #["population", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Diretriz atual conferida: RCRI/AUB-HAS2 no não-cardíaco; VSG-CRI especificamente em cirurgia vascular arterial; capacidade funcional e condições instáveis permanecem separadas." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Seis preditores e classes correspondem ao RCRI original; 6,6% preserva a tabela auditada embora o abstract arredonde para 7%." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let classes : Array RiskClass := #[.i, .ii, .iii, .iv]
  let scoreSchema := (NumberRange.fromNats 0 6).schema true
  let riskSchema := .obj #[("type", .str "number"), ("enum", .arr (classes.map fun risk => .num risk.riskPercent))]
  { id := calculatorId
    name := "Escore de Lee (RCRI original)"
    category := "perioperative-anesthesia"
    description := "Estima complicações cardíacas maiores na cirurgia não cardíaca maior pelo RCRI de Lee original"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Lee TH, et al. Circulation. 1999;100(10):1043-1049. DOI: 10.1161/01.CIR.100.10.1043.",
      "Gualandro DM, et al. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590.",
      "Thompson A, et al. Circulation. 2024. DOI: 10.1161/CIR.0000000000001285.",
      "Halvorsen S, et al. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270."
    ]
    inputSchemaJson := Schema.object (#["hasHighRiskSurgery", "hasIschemicHeartDisease", "hasCongestiveHeartFailure",
      "hasCerebrovascularDisease", "hasInsulinTherapyForDiabetes", "hasCreatinineGreaterThan2MgDl"].map
        fun name => (name, Schema.boolean))
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("riskClass", Schema.stringEnum (classes.map RiskClass.code)),
      ("majorCardiacComplicationRiskPercent", riskSchema)
    ] scoreSchema
    scoreBands := #[
      { key := RiskClass.i.code, label := "Classe I",
        shortLabel := some "I", min := 0, max := 0, tone := RiskClass.i.tone },
      { key := RiskClass.ii.code, label := "Classe II",
        shortLabel := some "II", min := 1, max := 1, tone := RiskClass.ii.tone },
      { key := RiskClass.iii.code, label := "Classe III",
        shortLabel := some "III", min := 2, max := 2, tone := RiskClass.iii.tone },
      { key := RiskClass.iv.code, label := "Classe IV",
        shortLabel := some "IV", min := 3, max := 6, tone := RiskClass.iv.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Lee
