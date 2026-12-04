module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Bisap

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "bisap-mortalidade-de-pancreatite"
def clinicalVersion := "2.0.0"

private def bunRange := NumberRange.fromNats 0 250
private def sirsRange := NumberRange.fromNats 0 4
private def ageRange := NumberRange.fromNats 18 120

structure Input where
  bunMgDl : JsonNum
  alteredMentalStatus : Bool
  sirsCriteriaCount : Nat
  ageYears : Nat
  pleuralEffusion : Bool

def parseInput (json : Value) : Option Input := do
  let bun ← bunRange.read json "bunMgDl"
  let mental ← json.getBool? "alteredMentalStatus"
  let sirs ← (sirsRange.read json "sirsCriteriaCount").bind JsonNum.toInt?
  let age ← (ageRange.read json "ageYears").bind JsonNum.toInt?
  let effusion ← json.getBool? "pleuralEffusion"
  return ⟨bun, mental, sirs.toNat, age.toNat, effusion⟩

def criteria (input : Input) : Vector Bool 5 := #v[
  (ExactRat.ofJsonNum input.bunMgDl).gt (ExactRat.ofNat 25),
  input.alteredMentalStatus,
  decide (2 ≤ input.sirsCriteriaCount),
  decide (60 < input.ageYears),
  input.pleuralEffusion
]

def score (input : Input) : Nat := (criteria input).count true

theorem score_le_five (input : Input) : score input ≤ 5 :=
  Vector.count_le_size

theorem scoring_cutoffs (input : Input) :
    ((criteria input)[0] = true ↔ (ExactRat.ofNat 25).ltProp (ExactRat.ofJsonNum input.bunMgDl)) ∧
    ((criteria input)[2] = true ↔ 2 ≤ input.sirsCriteriaCount) ∧
    ((criteria input)[3] = true ↔ 60 < input.ageYears) := by
  simp [criteria, ExactRat.gt_iff_ltProp]

theorem each_new_criterion_adds_one (input : Input) (index : Nat) (inRange : index < 5)
    (notPresent : (criteria input)[index] = false) :
    ((criteria input).set index true).count true = score input + 1 := by
  simp [score, Vector.count_set inRange, notPresent]

def validationMortalityTenths (points : Fin 6) : Nat :=
  (#v[1, 5, 19, 53, 127, 225] : Vector Nat 6)[points]

theorem validation_mortality_strictly_increases :
    ∀ first second : Fin 6, first < second →
      validationMortalityTenths first < validationMortalityTenths second := by decide

def isHighRisk (points : Nat) : Bool := decide (3 ≤ points)

theorem high_risk_iff (points : Nat) : isHighRisk points = true ↔ 3 ≤ points := by
  simp [isHighRisk]

private def yesNo (value : Bool) : String := if value then "sim" else "não"

private def row (label value : String) (present : Bool) : BreakdownItem :=
  { label, value := .str value, points := some (JsonNum.ofNat present.toNat) }

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let high := isHighRisk points
  let flags := criteria input
  let tenths := validationMortalityTenths ⟨points, Nat.lt_succ_of_le (score_le_five input)⟩
  let mortality := JsonNum.ofScaled (Int.ofNat tenths) 1
  let mortalityDisplay := mortality.toString.replace "." "," ++ "%"
  { title := "BISAP"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := if high then .danger else .success
    metrics := some #[
      { label := "Estrato"
        value := .str (if high then "maior risco (BISAP >=3)" else "abaixo do limiar de maior risco") },
      { label := "Mortalidade hospitalar na validação original", value := .str mortalityDisplay }
    ]
    breakdown := some #[
      row "BUN >25 mg/dL" s!"{formatInputNumber input.bunMgDl} mg/dL" flags[0],
      row "Desorientação ou alteração mental mais grave" (yesNo input.alteredMentalStatus) flags[1],
      row "SIRS >=2 critérios" s!"{input.sirsCriteriaCount} de 4 critérios" flags[2],
      row "Idade >60 anos" s!"{input.ageYears} anos" flags[3],
      row "Derrame pleural" (yesNo input.pleuralEffusion) flags[4]
    ]
    interpretation :=
      { severity := if high then .high else .low
        summary := if high then s!"BISAP {points}: grupo de maior risco pelo limiar validado (>=3)."
          else s!"BISAP {points}: abaixo do limiar de maior risco, sem excluir pancreatite grave."
        recommendationLevel := if high then .recommend else .consider
        recommendations := if high then #[
          "BISAP >=3: a diretriz iLATAM-AP 2026 recomenda unidade de cuidados intermediários ou monitorizada; se indisponível, mantenha vigilância estreita.",
          "Classifique a gravidade pela Atlanta Revisada, avalie falência orgânica e reavalie SIRS; a necessidade de UTI depende da resposta ao suporte e da persistência da falência orgânica."
        ] else #[
          "BISAP <3 não exclui pancreatite grave: classifique pela Atlanta Revisada e reavalie SIRS e falência orgânica durante a evolução."
        ]
        warnings := #[
          { level := .info
            message := "Calcule o BISAP com os piores valores e achados das primeiras 24 horas; o escore não substitui reavaliação seriada." },
          { level := .caution
            message := "A mortalidade exibida é a proporção bruta da coorte de validação original e não uma probabilidade individual contemporânea." },
          { level := .caution
            message := "A acurácia preditiva do BISAP é limitada; falência orgânica persistente por mais de 48 horas define pancreatite grave na Atlanta Revisada." },
          { level := .caution
            message := "Implementação restrita a adultos; BISAP e Ranson não estão prontamente validados para pancreatite aguda pediátrica." }
        ] }
    extraFields := #[
      ("score", Value.ofNat points),
      ("isHighRisk", .bool high),
      ("validationCohortMortalityPercent", .num mortality)
    ] }

theorem recommends_monitoring_iff (input : Input) :
    (calculate input).interpretation.recommendationLevel = .recommend ↔ 3 ≤ score input := by
  by_cases high : 3 ≤ score input <;> simp [calculate, isHighRisk, high]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "five_point_score_bound",
      "strict_bun_and_age_cutoffs_and_inclusive_sirs_cutoff",
      "each_new_criterion_adds_one_point",
      "validation_cohort_table_is_strictly_increasing",
      "risk_band_and_monitoring_recommendation_begin_at_three"
    ]
    unverifiedScope := #[
      "Adult scope, first-24-hour measurements, SIRS count, altered mental status, and pleural effusion rely on caller assessments.",
      "Wu et al. imputed missing measurements as normal during validation. MedCalc requires all five components.",
      "The Table 2 mortality proportions are for the original validation cohort. Individual prognosis and choice of care setting require clinical assessment."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none =>
    let reason := if (json.getInt? "ageYears").any (· < 18) then
      "BISAP não aplicável a menores de 18 anos nesta implementação adulta."
    else "Informe BUN, estado mental, contagem de critérios de SIRS, idade e derrame pleural."
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Wu BU, et al. Gut. 2008;57(12):1698-1703, Table 2. DOI: 10.1136/gut.2008.152702"
        url := "https://doi.org/10.1136/gut.2008.152702"
        version := "2008" },
      { id := "reference-2"
        citation := "Cárdenas-Jaén K, et al. iLATAM-AP. United European Gastroenterol J. 2026;14(5):e70190. DOI: 10.1002/ueg2.70190"
        url := "https://doi.org/10.1002/ueg2.70190"
        version := "2026" },
      { id := "reference-3"
        citation := "IAP/APA/EPC/IPC/JPS Working Group. Pancreatology. 2025;25(6):770-814. DOI: 10.1016/j.pan.2025.04.020"
        url := "https://doi.org/10.1016/j.pan.2025.04.020"
        version := "2025" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "BISAP soma BUN >25 mg/dL, alteração mental, SIRS ≥2 critérios, idade >60 e derrame pleural, com valores das primeiras 24 horas; total 0–5."
        sources := #[{ sourceId := "reference-1", locator := "Wu 2008, Results: Derivation of the BISAP score, Figure 1, primeiras 24 horas" }]
        declarations := #["MedCalc.Calculators.Bisap.criteria", "MedCalc.Calculators.Bisap.score"]
        theorems := #["MedCalc.Calculators.Bisap.score_le_five", "MedCalc.Calculators.Bisap.scoring_cutoffs", "MedCalc.Calculators.Bisap.each_new_criterion_adds_one"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: cinco variáveis binárias: BUN >25 mg/dL, alteração mental, SIRS, idade >60 e derrame pleural. A definição de SIRS requer pelo menos dois critérios. O máximo é 5." },
      { id := "classification-1"
        kind := .classification
        statement := "Mortalidade histórica por escore 0–5: 0,1%, 0,5%, 1,9%, 5,3%, 12,7%, 22,5%; ≥3 marca maior risco e orientação de monitorização, sem substituir Atlanta Revisada."
        sources := #[{ sourceId := "reference-1", locator := "Wu 2008, Table 2: Observed mortality vs BISAP score, coluna Validation cohort; Discussion, score = 3" }]
        declarations := #["MedCalc.Calculators.Bisap.validationMortalityTenths", "MedCalc.Calculators.Bisap.isHighRisk", "MedCalc.Calculators.Bisap.calculate"]
        theorems := #["MedCalc.Calculators.Bisap.validation_mortality_strictly_increases", "MedCalc.Calculators.Bisap.high_risk_iff", "MedCalc.Calculators.Bisap.recommends_monitoring_iff"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: mortalidade de 0,1/0,5/1,9/5,3/12,7/22,5% nos escores 0–5, na coorte de validação. O risco aumenta de forma importante a partir de 3. São proporções históricas, não previsões individuais." }
    ]
    publicDocs := #[
      { toolId := some "bisap-mortalidade-de-pancreatite"
        method := "Escore BISAP de cinco fatores nas primeiras 24 horas."
        population := "Adultos com pancreatite aguda."
        variant := "BISAP original em adultos, com contexto iLATAM-AP 2026."
        calculation := "Um ponto para BUN >25, alteração mental, SIRS ≥2, idade >60 e derrame pleural; total 0–5."
        thresholds := "≥3 maior risco. Mortalidade histórica exibida para 0–5: 0,1%, 0,5%, 1,9%, 5,3%, 12,7%, 22,5%."
        interpretation := "Apoia monitorização; diretriz iLATAM recomenda cuidado intermediário/monitorado em BISAP ≥3."
        limitations := "Utilizar piores achados das primeiras 24 horas; baixo escore não exclui pancreatite grave. Percentuais são de coorte histórica, sem calibração individual."
        inputs := #[
          { label := "BUN", unit := "mg/dL", notes := some "Não confundir com ureia total" },
          { label := "Estado mental e derrame pleural", unit := "sim/não" },
          { label := "Critérios de SIRS", unit := "contagem 0–4" },
          { label := "Idade", unit := "anos", notes := some "Inteira, 18–120" }
        ]
        sources := #[
          { id := "wu2008"
            reference := .evidence "reference-1" (some "Wu BU, et al. Gut. 2008;57:1698–1703. DOI:10.1136/gut.2008.152702.") (some "https://gut.bmj.com/content/57/12/1698")
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Trechos primários indexados sobre derivação, validação e desfecho intra-hospitalar conferidos; tabela integral de mortalidade por ponto não foi reaberta." },
          { id := "ilatam2026"
            reference := .evidence "reference-2" (some "Cárdenas-Jaén K, et al. iLATAM-AP. United European Gastroenterol J. 2026;14:e70190.") (some "https://onlinelibrary.wiley.com/doi/10.1002/ueg2.70190")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Seções 3.1.6–3.1.7 conferidas: limitações dos escores, BISAP/SIRS na rotina e BISAP ≥3 para cuidado intermediário; falência orgânica prevalece." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os cinco componentes e as seis proporções de mortalidade coincidem com a coorte de validação de Wu, tabela 2. A coorte de derivação teve percentuais diferentes." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore BISAP"
    category := "gastro-hepatology"
    description := "Estratifica mortalidade hospitalar precoce em adultos nas primeiras 24 horas da pancreatite aguda"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Wu BU, et al. Gut. 2008;57(12):1698-1703, Table 2. DOI: 10.1136/gut.2008.152702",
      "Cárdenas-Jaén K, et al. iLATAM-AP. United European Gastroenterol J. 2026;14(5):e70190. DOI: 10.1002/ueg2.70190",
      "IAP/APA/EPC/IPC/JPS Working Group. Pancreatology. 2025;25(6):770-814. DOI: 10.1016/j.pan.2025.04.020"
    ]
    inputSchemaJson := Schema.object #[
      ("bunMgDl", bunRange.schema),
      ("alteredMentalStatus", Schema.boolean),
      ("sirsCriteriaCount", sirsRange.schema true),
      ("ageYears", ageRange.schema true),
      ("pleuralEffusion", Schema.boolean)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 5).schema true),
      ("isHighRisk", Schema.boolean),
      ("validationCohortMortalityPercent", .obj #[
        ("type", .str "number"),
        ("enum", .arr (Array.ofFn fun (points : Fin 6) =>
          Value.ofScaled (Int.ofNat (validationMortalityTenths points)) 1))
      ])
    ]
    scoreBands := #[
      { key := "below-threshold", label := "Abaixo do limiar de maior risco",
        shortLabel := some "Abaixo", min := 0, max := 2, tone := .success },
      { key := "higher", label := "Maior risco",
        shortLabel := some "Maior risco", min := 3, max := 5, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Bisap
