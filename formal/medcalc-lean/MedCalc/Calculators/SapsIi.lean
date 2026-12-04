module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.SapsIi

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "saps-ii-gravidade-em-cti"
def clinicalVersion : String := "1.2.0"

inductive ChronicDisease where
  | none | metastaticCancer | hematologicMalignancy | aids

def ChronicDisease.code : ChronicDisease → String
  | .none => "none"
  | .metastaticCancer => "metastatic-cancer"
  | .hematologicMalignancy => "hematologic-malignancy"
  | .aids => "aids"

def ChronicDisease.label : ChronicDisease → String
  | .none => "Nenhuma"
  | .metastaticCancer => "Câncer metastático"
  | .hematologicMalignancy => "Malignidade hematológica"
  | .aids => "AIDS"

def ChronicDisease.points : ChronicDisease → Fin 18
  | .none => 0
  | .metastaticCancer => 9
  | .hematologicMalignancy => 10
  | .aids => 17

def chronicDiseases : Array ChronicDisease := #[.none, .metastaticCancer, .hematologicMalignancy, .aids]

inductive AdmissionType where
  | scheduled | medical | unscheduled

def AdmissionType.code : AdmissionType → String
  | .scheduled => "scheduled-surgical"
  | .medical => "medical"
  | .unscheduled => "unscheduled-surgical"

def AdmissionType.label : AdmissionType → String
  | .scheduled => "Cirúrgica programada ≥24 h antes"
  | .medical => "Clínica"
  | .unscheduled => "Cirúrgica não programada/UTI imprevista"

def AdmissionType.title : AdmissionType → String
  | .unscheduled => "Cirúrgica não programada ou UTI pós-operatória imprevista"
  | admission => admission.label

def AdmissionType.points : AdmissionType → Fin 9
  | .scheduled => 0
  | .medical => 6
  | .unscheduled => 8

def admissionTypes : Array AdmissionType := #[.scheduled, .medical, .unscheduled]

inductive Ventilation where
  | unassisted
  | ventilated (pao2Fio2Ratio : JsonNum)

structure Input where
  ageYears : Nat
  heartRateBpm : JsonNum
  systolicBpMmHg : JsonNum
  temperatureC : JsonNum
  ventilation : Ventilation
  bloodUreaNitrogenMgDl : JsonNum
  urineOutputMlDay : JsonNum
  sodiumMEqL : JsonNum
  potassiumMEqL : JsonNum
  bicarbonateMEqL : JsonNum
  bilirubinMgDl : JsonNum
  whiteBloodCell10e3PerUl : JsonNum
  glasgowComaScale : Nat
  chronicDisease : ChronicDisease
  admissionType : AdmissionType

def ageRange : NumberRange := NumberRange.fromNats 18 9007199254740991
def glasgowRange : NumberRange := NumberRange.fromNats 3 15

def nonnegativeNumber (json : Value) (field : String) : Option JsonNum := do
  let n ← json.getNum? field
  if (n.neg && n.mantissa != 0) || !n.toFloat.isFinite then none else some n

def optionalNonnegativeNumber (json : Value) (field : String) : Option (Option JsonNum) :=
  if (json.getField? field).isNone then some none else (nonnegativeNumber json field).map some

def ventilationInput (ventilated : Bool) (ratio : Option JsonNum) : Option Ventilation :=
  if ventilated then ratio.map Ventilation.ventilated else some .unassisted

def parseInput (json : Value) : Option Input := do
  let age ← (← ageRange.read json "ageYears").toInt?
  let enabled ← json.getBool? "isMechanicallyVentilated"
  let ratio ← optionalNonnegativeNumber json "pao2Fio2Ratio"
  let gcs ← (← glasgowRange.read json "glasgowComaScale").toInt?
  let chronicCode ← json.getStr? "chronicDisease"
  let admissionCode ← json.getStr? "admissionType"
  return {
    ageYears := age.toNat
    heartRateBpm := ← nonnegativeNumber json "heartRateBpm"
    systolicBpMmHg := ← nonnegativeNumber json "systolicBpMmHg"
    temperatureC := ← nonnegativeNumber json "temperatureC"
    ventilation := ← ventilationInput enabled ratio
    bloodUreaNitrogenMgDl := ← nonnegativeNumber json "bloodUreaNitrogenMgDl"
    urineOutputMlDay := ← nonnegativeNumber json "urineOutputMlDay"
    sodiumMEqL := ← nonnegativeNumber json "sodiumMEqL"
    potassiumMEqL := ← nonnegativeNumber json "potassiumMEqL"
    bicarbonateMEqL := ← nonnegativeNumber json "bicarbonateMEqL"
    bilirubinMgDl := ← nonnegativeNumber json "bilirubinMgDl"
    whiteBloodCell10e3PerUl := ← nonnegativeNumber json "whiteBloodCell10e3PerUl"
    glasgowComaScale := gcs.toNat
    chronicDisease := ← chronicDiseases.find? (·.code == chronicCode)
    admissionType := ← admissionTypes.find? (·.code == admissionCode) }

def scoreBelow (number : JsonNum) (bands : List (Nat × Fin bound)) (fallback : Fin bound) : Fin bound :=
  let value := ExactRat.ofJsonNum number
  (bands.find? (fun band => value.lt (ExactRat.ofNat band.1))).map Prod.snd |>.getD fallback

def agePoints (age : Nat) : Fin 19 :=
  if age < 40 then 0 else if age < 60 then 7 else if age < 70 then 12
  else if age < 75 then 15 else if age < 80 then 16 else 18

def glasgowPoints (gcs : Nat) : Fin 27 :=
  if gcs < 6 then 26 else if gcs < 9 then 13 else if gcs < 11 then 7 else if gcs < 14 then 5 else 0

def Ventilation.points : Ventilation → Fin 12
  | .unassisted => 0
  | .ventilated ratio => scoreBelow ratio [(100, 11), (200, 9)] 6

def Ventilation.display : Ventilation → DisplayValue
  | .unassisted => .str "não ventilado"
  | .ventilated ratio => .num ratio

structure Points where
  age : Fin 19
  heartRate : Fin 12
  systolicBp : Fin 14
  temperature : Fin 4
  oxygenation : Fin 12
  ureaNitrogen : Fin 11
  urineOutput : Fin 12
  sodium : Fin 6
  potassium : Fin 4
  bicarbonate : Fin 7
  bilirubin : Fin 10
  whiteBloodCell : Fin 13
  glasgow : Fin 27
  chronicDisease : Fin 18
  admissionType : Fin 9

def points (input : Input) : Points :=
  { age := agePoints input.ageYears
    heartRate := scoreBelow input.heartRateBpm [(40, 11), (70, 2), (120, 0), (160, 4)] 7
    systolicBp := scoreBelow input.systolicBpMmHg [(70, 13), (100, 5), (200, 0)] 2
    temperature := scoreBelow input.temperatureC [(39, 0)] 3
    oxygenation := input.ventilation.points
    ureaNitrogen := scoreBelow input.bloodUreaNitrogenMgDl [(28, 0), (84, 6)] 10
    urineOutput := scoreBelow input.urineOutputMlDay [(500, 11), (1000, 4)] 0
    sodium := scoreBelow input.sodiumMEqL [(125, 5), (145, 0)] 1
    potassium := scoreBelow input.potassiumMEqL [(3, 3), (5, 0)] 3
    bicarbonate := scoreBelow input.bicarbonateMEqL [(15, 6), (20, 3)] 0
    bilirubin := scoreBelow input.bilirubinMgDl [(4, 0), (6, 4)] 9
    whiteBloodCell := scoreBelow input.whiteBloodCell10e3PerUl [(1, 12), (20, 0)] 3
    glasgow := glasgowPoints input.glasgowComaScale
    chronicDisease := input.chronicDisease.points
    admissionType := input.admissionType.points }

def Points.total (p : Points) : Nat :=
  p.age.val + p.heartRate.val + p.systolicBp.val + p.temperature.val + p.oxygenation.val + p.ureaNitrogen.val
    + p.urineOutput.val + p.sodium.val + p.potassium.val + p.bicarbonate.val + p.bilirubin.val
    + p.whiteBloodCell.val + p.glasgow.val + p.chronicDisease.val + p.admissionType.val

def mortalityPercent (score : Nat) : JsonNum :=
  let logit := -7.7631 + 0.0737 * Float.ofNat score + 0.9971 * (Float.ofNat (score + 1)).log
  let odds := logit.exp
  floatRoundedToJsonNum ((odds / (1 + odds)) * 100) 1

def calculate (input : Input) : SimpleClinicalResult :=
  let p := points input
  let total := p.total
  let mortality := mortalityPercent total
  let row (label : String) (value : DisplayValue) (weight : Nat) (unit : Option String := none) : BreakdownItem :=
    { label, value, unit, points := some (JsonNum.ofNat weight) }
  { title := "SAPS II"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := .neutral
    metrics := some #[{ label := "Probabilidade do modelo original (1993)", value := .num mortality, unit := some "%" }]
    breakdown := some #[
      row "Idade" (.num (JsonNum.ofNat input.ageYears)) p.age.val (some "anos"),
      row "Frequência cardíaca" (.num input.heartRateBpm) p.heartRate.val (some "bpm"),
      row "Pressão sistólica" (.num input.systolicBpMmHg) p.systolicBp.val (some "mmHg"),
      row "Temperatura >=39 °C" (.str (if p.temperature.val = 3 then "sim" else "não")) p.temperature.val,
      row "PaO2/FiO2" input.ventilation.display p.oxygenation.val,
      row "Ureia nitrogenada" (.num input.bloodUreaNitrogenMgDl) p.ureaNitrogen.val (some "mg/dL"),
      row "Diurese em 24 h" (.num input.urineOutputMlDay) p.urineOutput.val (some "mL"),
      row "Sódio" (.num input.sodiumMEqL) p.sodium.val (some "mEq/L"),
      row "Potássio" (.num input.potassiumMEqL) p.potassium.val (some "mEq/L"),
      row "Bicarbonato" (.num input.bicarbonateMEqL) p.bicarbonate.val (some "mEq/L"),
      row "Bilirrubina" (.num input.bilirubinMgDl) p.bilirubin.val (some "mg/dL"),
      row "Leucócitos" (.num input.whiteBloodCell10e3PerUl) p.whiteBloodCell.val (some "10^3/uL"),
      row "Glasgow" (.num (JsonNum.ofNat input.glasgowComaScale)) p.glasgow.val,
      row "Doença crônica" (.str input.chronicDisease.label) p.chronicDisease.val,
      row "Tipo de admissão" (.str input.admissionType.label) p.admissionType.val
    ]
    interpretation :=
      { severity := .none
        summary := s!"SAPS II {total}; probabilidade de mortalidade hospitalar pelo modelo original: {mortality.toString}%."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Use para estratificação prognóstica de coortes de UTI, auditoria e comunicação de gravidade, não como decisão terapêutica isolada."
        ]
        warnings := #[
          { level := .caution
            message := "Use o pior valor de cada variável nas primeiras 24 horas de UTI e o Glasgow confiável anterior à sedação ou paralisia." },
          { level := .info
            message := "O estudo original excluiu menores de 18 anos, queimados, unidade coronariana e cirurgia cardíaca; valide a aplicabilidade antes de usar para prognóstico individual." },
          { level := .caution
            message := "A equação de 1993 não é uma categoria individual de risco e pode estar descalibrada em UTIs atuais. Evidência nacional francesa de 2015-2025 encontrou superestimação sistemática; use calibração local para benchmarking." },
          { level := .info
            message := "No Brasil, a RDC Anvisa 7/2010 exige um sistema prognóstico sustentado pela literatura, sem impor SAPS II. Documentos assistenciais atuais podem adotar SAPS 3; siga o padrão institucional e não misture os modelos." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("mortalityPercent", .num mortality)] }

theorem ventilation_requires_pf_ratio : ventilationInput true none = none := rfl

theorem unsupported_pf_ratio_does_not_score (ratio : Option JsonNum) :
    (ventilationInput false ratio).map Ventilation.points = some 0 := rfl

theorem supported_respiration_bands (ratio : JsonNum) :
    let pf := ExactRat.ofJsonNum ratio
    let score := (Ventilation.ventilated ratio).points.val
    (score = 11 ↔ pf.ltProp (ExactRat.ofNat 100)) ∧
    (score = 9 ↔ ¬ pf.ltProp (ExactRat.ofNat 100) ∧ pf.ltProp (ExactRat.ofNat 200)) ∧
    (score = 6 ↔ ¬ pf.ltProp (ExactRat.ofNat 100) ∧ ¬ pf.ltProp (ExactRat.ofNat 200)) := by
  let pf := ExactRat.ofJsonNum ratio
  by_cases low : pf.ltProp (ExactRat.ofNat 100) <;> by_cases upper : pf.ltProp (ExactRat.ofNat 200) <;>
    simp [Ventilation.points, scoreBelow, ExactRat.lt_iff_ltProp, ← show pf = ExactRat.ofJsonNum ratio from rfl, low, upper] <;> decide

theorem glasgow_scoring_bands (gcs : Nat) :
    ((glasgowPoints gcs).val = 26 ↔ gcs < 6) ∧
    ((glasgowPoints gcs).val = 13 ↔ 6 ≤ gcs ∧ gcs < 9) ∧
    ((glasgowPoints gcs).val = 7 ↔ 9 ≤ gcs ∧ gcs < 11) ∧
    ((glasgowPoints gcs).val = 5 ↔ 11 ≤ gcs ∧ gcs < 14) ∧
    ((glasgowPoints gcs).val = 0 ↔ 14 ≤ gcs) := by
  unfold glasgowPoints
  by_cases six : gcs < 6 <;> by_cases nine : gcs < 9 <;>
    by_cases eleven : gcs < 11 <;> by_cases fourteen : gcs < 14 <;>
    simp [six, nine, eleven, fourteen] <;> omega

theorem chronic_and_admission_weights :
    ChronicDisease.none.points.val = 0 ∧ ChronicDisease.metastaticCancer.points.val = 9 ∧
    ChronicDisease.hematologicMalignancy.points.val = 10 ∧ ChronicDisease.aids.points.val = 17 ∧
    AdmissionType.scheduled.points.val = 0 ∧ AdmissionType.medical.points.val = 6 ∧
    AdmissionType.unscheduled.points.val = 8 := by decide

theorem raw_score_at_most_163 (p : Points) : p.total ≤ 163 := by
  have := p.age.isLt
  have := p.heartRate.isLt
  have := p.systolicBp.isLt
  have := p.temperature.isLt
  have := p.oxygenation.isLt
  have := p.ureaNitrogen.isLt
  have := p.urineOutput.isLt
  have := p.sodium.isLt
  have := p.potassium.isLt
  have := p.bicarbonate.isLt
  have := p.bilirubin.isLt
  have := p.whiteBloodCell.isLt
  have := p.glasgow.isLt
  have := p.chronicDisease.isLt
  have := p.admissionType.isLt
  unfold Points.total
  omega

theorem no_treatment_level (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["ventilation_requires_paO2_fiO2_and_bands_6_9_11", "unassisted_oxygenation_adds_zero",
      "glasgow_scoring_bands", "chronic_and_admission_weights", "raw_score_at_most_163", "no_treatment_recommendation"]
    unverifiedScope := #[
      "This is the original 1993 hospital mortality model for adult ICU populations. Worst values in the first 24 hours, reliable pre-sedation Glasgow and eligibility must be assessed clinically.",
      "The logistic model uses binary64 logarithm and exponential with one-decimal display rounding. Numerical accuracy, calibration, individual prognosis and treatment decisions are outside the proofs.",
      "Burn, coronary care and cardiac surgical patients were outside the original study. Modern cohort recalibration is outside this calculator.",
      "Urine output is entered in mL per 24 hours. The clinician supplies the 24-hour equivalent for shorter observation intervals and selects the highest-scoring underlying disease."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe variáveis válidas para o SAPS II."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def nonnegativeNumberSchema : Value :=
  .obj #[("type", .str "number"), ("minimum", Value.ofNat 0)]

def withPoints (label : String) (points : Nat) : String :=
  if points = 0 then s!"{label} (0)" else s!"{label} (+{points})"

def choiceSchema (choices : Array α) (code title : α → String) : Value :=
  .obj #[("type", .str "string"), ("oneOf", .arr (choices.map fun choice =>
    .obj #[("const", .str (code choice)), ("title", .str (title choice))]))]

def inputSchema : Value :=
  let numeric := nonnegativeNumberSchema
  let base := Schema.object #[
    ("ageYears", ageRange.schema true), ("heartRateBpm", numeric), ("systolicBpMmHg", numeric),
    ("temperatureC", numeric), ("isMechanicallyVentilated", Schema.boolean),
    ("bloodUreaNitrogenMgDl", numeric), ("urineOutputMlDay", numeric),
    ("sodiumMEqL", numeric), ("potassiumMEqL", numeric), ("bicarbonateMEqL", numeric),
    ("bilirubinMgDl", numeric), ("whiteBloodCell10e3PerUl", numeric), ("glasgowComaScale", glasgowRange.schema true),
    ("chronicDisease", choiceSchema chronicDiseases ChronicDisease.code (fun c => withPoints c.label c.points.val)),
    ("admissionType", choiceSchema admissionTypes AdmissionType.code (fun a => withPoints a.title a.points.val))
  ] #[("pao2Fio2Ratio", numeric)]
  match base with
  | .obj fields => .obj (fields ++ #[
    ("if", Schema.object #[("isMechanicallyVentilated", .obj #[("const", .bool true)])]),
    ("then", .obj #[("required", .arr #[.str "pao2Fio2Ratio"])])])
  | schema => schema

def evidence : ScientificEvidence :=
  { sources := #[
    { id := "modelo-2002"
      citation := "The effects of two methods for customising the original SAPS II model for intensive care patients from South England. Anaesthesia. 2002. DOI: 10.1046/j.1365-2044.2002.02698_2.x."
      url := "https://associationofanaesthetists-publications.onlinelibrary.wiley.com/doi/10.1046/j.1365-2044.2002.02698_2.x"
      version := "2002, tabela dos modelos original e recalibrados" },
    { id := "grade-2025"
      citation := "Monti G, et al. PPI-SEPSIS, A multinational randomized trial of mega-dose esomeprazole as anti-inflammatory agent in sepsis. Crit Care Med. 2025. Supplemental online content, Table S2."
      url := "https://cdn-links.lww.com/permalink/ccm/h/ccm_53_8_2025_04_24_monti_ccmed-d-24-01627_sdc1.pdf"
      version := "2025, suplemento, pp. 13–14" },
      { id := "ref-1"
        citation := "Le Gall JR, Lemeshow S, Saulnier F. JAMA. 1993;270(24):2957-2963. DOI: 10.1001/jama.1993.03510240069035."
        url := "https://doi.org/10.1001/jama.1993.03510240069035"
        version := "1993" },
      { id := "ref-2"
        citation := "JAMA. Errors in Tables. 1994;271(17):1321. DOI: 10.1001/jama.1994.03510410033028 (CPAP clarification)."
        url := "https://doi.org/10.1001/jama.1994.03510410033028"
        version := "1994" },
      { id := "ref-3"
        citation := "Kamel T, Boulain T. Crit Care. 2026;30:186. DOI: 10.1186/s13054-026-05948-4."
        url := "https://doi.org/10.1186/s13054-026-05948-4"
        version := "2026" },
      { id := "ref-4"
        citation := "Brasil. Anvisa. RDC nº 7, de 24 de fevereiro de 2010, art. 48."
        url := "https://bvsms.saude.gov.br/bvs/saudelegis/anvisa/2010/res0007_24_02_2010.html"
        version := "2010" }
    ]
    claims := #[
      { id := "score-and-mortality"
        kind := .formula
        statement := "SAPS II soma a tabela original de pontos e estima mortalidade pela transformação logística de −7,7631 + 0,0737×escore + 0,9971×ln(escore+1)."
        sources := #[{ sourceId := "grade-2025", locator := "Tabela suplementar S2, pp. 13–14, domínios, unidades e pontos" }, { sourceId := "modelo-2002", locator := "Tabela de modelos logísticos, linha Original model, logit O" }, { sourceId := "ref-1", locator := "Resumo original, Results, número de variáveis e desfecho" }]
        declarations := #["MedCalc.Calculators.SapsIi.points", "MedCalc.Calculators.SapsIi.Points.total", "MedCalc.Calculators.SapsIi.mortalityPercent", "MedCalc.Calculators.SapsIi.calculate"]
        theorems := #["MedCalc.Calculators.SapsIi.raw_score_at_most_163", "MedCalc.Calculators.SapsIi.glasgow_scoring_bands", "MedCalc.Calculators.SapsIi.supported_respiration_bands", "MedCalc.Calculators.SapsIi.chronic_and_admission_weights"]
        support := .sourceVerified
        notes := "Conferidos tempos, unidades e pesos dos 17 termos na reprodução integral da grade. A publicação de validação inglesa reproduz os três coeficientes do modelo original antes de recalibrá-lo. A prova limita o total, sem afirmar precisão transcendental da probabilidade." },
      { id := "first-day-domain"
        kind := .domain
        statement := "O escore usa piores valores das primeiras 24 horas na UTI adulta; PaO₂/FiO₂ só pontua com ventilação ou CPAP. BUN e ureia não são unidades intercambiáveis."
        sources := #[{ sourceId := "grade-2025", locator := "Tabela S2, pp. 13–14, critérios de seleção dos valores, ventilação/CPAP e BUN" }, { sourceId := "ref-2", locator := "Errors in Tables, JAMA 1994, p. 1321, correção de CPAP nas Tabelas 3 e 4" }, { sourceId := "ref-1", locator := "Métodos e exclusões na população da coorte original" }]
        declarations := #["MedCalc.Calculators.SapsIi.parseInput", "MedCalc.Calculators.SapsIi.Ventilation.points", "MedCalc.Calculators.SapsIi.ChronicDisease.points", "MedCalc.Calculators.SapsIi.AdmissionType.points"]
        theorems := #["MedCalc.Calculators.SapsIi.ventilation_requires_pf_ratio", "MedCalc.Calculators.SapsIi.unsupported_pf_ratio_does_not_score", "MedCalc.Calculators.SapsIi.supported_respiration_bands", "MedCalc.Calculators.SapsIi.chronic_and_admission_weights"]
        support := .sourceVerified
        notes := "A errata desenvolve CPAP como pressão positiva contínua das vias aéreas. A Tabela S2 inclui 6 pontos para P/F ≥200 sob suporte, zero sem suporte e expressa os limites renais em BUN de 28 e 84 mg/dL." },
      { id := "calibration"
        kind := .recommendation
        statement := "A mortalidade calculada é a calibração histórica de 1993; o módulo não cria faixas locais de gravidade nem determina tratamento a partir da porcentagem."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, Objectives, Patients e Results, mortalidade hospitalar" }, { sourceId := "ref-3", locator := "Métodos e resultados de calibração da coorte francesa 2015–2024 e análise de sensibilidade de 2025" }]
        declarations := #["MedCalc.Calculators.SapsIi.calculate"]
        theorems := #["MedCalc.Calculators.SapsIi.no_treatment_level"]
        support := .sourceVerified
        notes := "Confirmada a diferença entre mortalidade observada e prevista pela equação de 1993 na coorte francesa. O percentual exibido corresponde ao modelo histórico e não é uma calibração brasileira." }
    ]
    publicDocs := #[
      { method := "SAPS II a partir dos piores valores das primeiras 24 h de UTI."
        population := "Adultos ≥18. Derivação excluiu queimados, unidade coronariana e cirurgia cardíaca."
        variant := "Modelo original SAPS II 1993; sem recalibração local."
        calculation := "Soma da tabela (máximo 163); logit=−7,7631+0,0737×score+0,9971×ln(score+1); probabilidade=exp(logit)/(1+exp(logit)). Só a maior categoria crônica pontua."
        thresholds := "P/F só pontua com VM/CPAP; mesmo P/F ≥200 recebe 6 nesse ramo. Sem VM/CPAP recebe 0. Não cria bandas individuais de risco."
        interpretation := "Percentual histórico de mortalidade hospitalar para enquadramento populacional, não previsão individual nem tratamento."
        limitations := "BUN não é ureia: quando necessário BUN=ureia×0,467. Calibração pode variar por época/UTI; não equivale ao SAPS 3. GCS sob sedação pode enviesar o resultado."
        inputs := #[
          { label := "Idade", unit := "anos" },
          { label := "FC/PAS/temperatura", unit := "bpm/mmHg/°C" },
          { label := "VM ou CPAP e PaO₂/FiO₂", unit := "Sim/Não e mmHg" },
          { label := "BUN/bilirrubina", unit := "mg/dL" },
          { label := "Diurese", unit := "mL/24 h" },
          { label := "Na/K/HCO₃", unit := "mEq/L" },
          { label := "Leucócitos", unit := "10³/µL" },
          { label := "GCS pré-sedação", unit := "3–15" },
          { label := "Doença crônica/admissão", unit := "categorias" }
        ]
        sources := #[
          { id := "saps-equation"
            reference := .evidence "modelo-2002" (some "The effects of two methods for customising the original SAPS II model for intensive care patients from South England. Anaesthesia. 2002.") (some "https://doi.org/10.1046/j.1365-2044.2002.02698_2.x")
            role := "definition"
            supports := #["calculation", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela dos modelos, linha Original model. A equação inclui o intercepto, o escore e o logaritmo natural de um mais o escore." },
          { id := "ppi-sepsis"
            reference := .evidence "grade-2025" (some "Monti et al. PPI-SEPSIS. Crit Care Med. 2025, suplemento, tabela S2.") none
            role := "definition"
            supports := #["inputs", "calculation", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Grade de pontos e unidades, piores valores nas primeiras 24 horas, ventilação e Glasgow antes da sedação, pp. 13–14." },
          { id := "saps1993"
            reference := .evidence "ref-1" (some "Le Gall JR, Lemeshow S, Saulnier F. A new Simplified Acute Physiology Score (SAPS II). JAMA. 1993;270:2957–2963. DOI: 10.1001/jama.1993.03510240069035.") (some "https://pubmed.ncbi.nlm.nih.gov/8254858/")
            role := "definition"
            supports := #["method", "population", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo conferido: 17 variáveis, mortalidade hospitalar, população e exclusões. Tabela completa/equação descritas pelo código não revalidadas no texto integral." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Grade, critérios de seleção das medidas e três coeficientes da equação conferidos. A mortalidade se refere à calibração de 1993." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 163).schema true
  { id := calculatorId
    name := "SAPS II (Gravidade em CTI)"
    category := "critical-care-sepsis"
    description := "Calcula SAPS II com os piores valores das primeiras 24 h e Glasgow pré-sedação"
    clinicalVersion := clinicalVersion
    references := #[
      "The effects of two methods for customising the original SAPS II model for intensive care patients from South England. Anaesthesia. 2002. DOI: 10.1046/j.1365-2044.2002.02698_2.x.",
      "Monti G, et al. PPI-SEPSIS, A multinational randomized trial of mega-dose esomeprazole as anti-inflammatory agent in sepsis. Crit Care Med. 2025. Supplemental online content, Table S2.",
      "Le Gall JR, Lemeshow S, Saulnier F. JAMA. 1993;270(24):2957-2963. DOI: 10.1001/jama.1993.03510240069035.",
      "JAMA. Errors in Tables. 1994;271(17):1321. DOI: 10.1001/jama.1994.03510410033028 (CPAP clarification).",
      "Kamel T, Boulain T. Crit Care. 2026;30:186. DOI: 10.1186/s13054-026-05948-4.",
      "Brasil. Anvisa. RDC nº 7, de 24 de fevereiro de 2010, art. 48."
    ]
    verification := verification
    inputSchemaJson := inputSchema
    resultSchemaJson := SimpleClinicalResult.schema #[("score", scoreSchema),
      ("mortalityPercent", (NumberRange.fromNats 0 100).schema)] scoreSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.SapsIi
