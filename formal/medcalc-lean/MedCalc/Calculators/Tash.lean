module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Tash

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "tash-risco-de-transfusao-macica"
def clinicalVersion := "1.1.0"

private def pressureRange := NumberRange.fromNats 30 260
private def hemoglobinRange := NumberRange.fromNats 1 25
private def pulseRange := NumberRange.fromNats 20 260
private def baseExcessRange : NumberRange := ⟨JsonNum.ofInt (-40), JsonNum.ofNat 20⟩

inductive FractureSeverity where
  | none | femur | pelvis

def FractureSeverity.key : FractureSeverity → String
  | .none => "none"
  | .femur => "openOrDislocatedFemur"
  | .pelvis => "unstablePelvic"

def FractureSeverity.label : FractureSeverity → String
  | .none => "Nenhum dos critérios de fratura"
  | .femur => "Fratura de fêmur aberta ou luxada"
  | .pelvis => "Fratura pélvica clinicamente instável"

def FractureSeverity.points : FractureSeverity → Nat
  | .none => 0
  | .femur => 3
  | .pelvis => 6

private def fractureValues : Array FractureSeverity := #[.none, .femur, .pelvis]

structure Input where
  male : Bool
  systolicBpMmHg : Nat
  hemoglobinGdl : JsonNum
  hasPositiveFast : Bool
  fractureSeverity : FractureSeverity
  heartRateBpm : Nat
  baseExcessMmolL : JsonNum

def parseInput (json : Value) : Option Input := do
  let male ← match json.getStr? "sex" with
    | some "female" => some false
    | some "male" => some true
    | _ => none
  let systolicBp ← (pressureRange.read json "systolicBpMmHg").bind JsonNum.toInt?
  let hemoglobin ← hemoglobinRange.read json "hemoglobinGdl"
  let hasPositiveFast ← json.getBool? "hasPositiveFast"
  let fractureKey ← json.getStr? "fractureSeverity"
  let fracture ← fractureValues.find? (fun value => value.key == fractureKey)
  let heartRate ← (pulseRange.read json "heartRateBpm").bind JsonNum.toInt?
  let baseExcess ← baseExcessRange.read json "baseExcessMmolL"
  return ⟨male, systolicBp.toNat, hemoglobin, hasPositiveFast, fracture, heartRate.toNat, baseExcess⟩

def scoreSystolicBp (pressure : Nat) : Nat :=
  if pressure < 100 then 4 else if pressure < 120 then 1 else 0

def scoreHemoglobin (hemoglobin : JsonNum) : Nat :=
  let value := ExactRat.ofJsonNum hemoglobin
  if value.lt (ExactRat.ofNat 7) then 8
  else if value.lt (ExactRat.ofNat 9) then 6
  else if value.lt (ExactRat.ofNat 10) then 4
  else if value.lt (ExactRat.ofNat 11) then 3
  else if value.lt (ExactRat.ofNat 12) then 2
  else 0

def scoreBaseExcess (baseExcess : JsonNum) : Nat :=
  let value := ExactRat.ofJsonNum baseExcess
  if value.lt (ExactRat.ofInt (-10)) then 4
  else if value.lt (ExactRat.ofInt (-6)) then 3
  else if value.lt (ExactRat.ofInt (-2)) then 1
  else 0

def scorePulse (pulse : Nat) : Nat := if 120 < pulse then 2 else 0

theorem systolic_bands (pressure : Nat) :
    (scoreSystolicBp pressure = 4 ↔ pressure < 100) ∧
    (scoreSystolicBp pressure = 1 ↔ 100 ≤ pressure ∧ pressure < 120) ∧
    (scoreSystolicBp pressure = 0 ↔ 120 ≤ pressure) := by
  unfold scoreSystolicBp
  split <;> (try split) <;> (simp_all <;> omega)

theorem pulse_awards_two_only_above_120 (pulse : Nat) :
    (scorePulse pulse = 2 ↔ 120 < pulse) ∧ (scorePulse pulse = 0 ↔ pulse ≤ 120) := by
  unfold scorePulse
  split <;> (simp_all <;> omega)

theorem hemoglobin_cutoff_values :
    scoreHemoglobin (JsonNum.ofNat 7) = 6 ∧ scoreHemoglobin (JsonNum.ofNat 9) = 4 ∧
    scoreHemoglobin (JsonNum.ofNat 10) = 3 ∧ scoreHemoglobin (JsonNum.ofNat 11) = 2 ∧
    scoreHemoglobin (JsonNum.ofNat 12) = 0 := by decide

theorem base_excess_cutoff_values :
    scoreBaseExcess (JsonNum.ofInt (-10)) = 3 ∧ scoreBaseExcess (JsonNum.ofInt (-6)) = 1 ∧
    scoreBaseExcess (JsonNum.ofInt (-2)) = 0 := by decide

theorem pelvis_awards_six_more_than_femur_or_none :
    FractureSeverity.pelvis.points = 6 ∧ FractureSeverity.femur.points = 3 ∧
    FractureSeverity.none.points = 0 :=
  ⟨rfl, rfl, rfl⟩

private def fastPoints (positive : Bool) : Nat := if positive then 3 else 0

def score (input : Input) : Nat :=
  input.male.toNat + scoreSystolicBp input.systolicBpMmHg + scoreHemoglobin input.hemoglobinGdl +
    fastPoints input.hasPositiveFast + input.fractureSeverity.points + scorePulse input.heartRateBpm +
    scoreBaseExcess input.baseExcessMmolL

private theorem hemoglobin_bound (measured : JsonNum) : scoreHemoglobin measured ≤ 8 := by
  simp only [scoreHemoglobin]
  split <;> (try split) <;> (try split) <;> (try split) <;> (try split) <;> decide

private theorem base_excess_bound (measured : JsonNum) : scoreBaseExcess measured ≤ 4 := by
  simp only [scoreBaseExcess]
  split <;> (try split) <;> (try split) <;> decide

theorem score_le_twenty_eight (input : Input) : score input ≤ 28 := by
  have sex : input.male.toNat ≤ 1 := by cases input.male <;> decide
  have bp : scoreSystolicBp input.systolicBpMmHg ≤ 4 := by
    unfold scoreSystolicBp
    split <;> (try split) <;> decide
  have hb := hemoglobin_bound input.hemoglobinGdl
  have fast : fastPoints input.hasPositiveFast ≤ 3 := by cases input.hasPositiveFast <;> decide
  have fracture : input.fractureSeverity.points ≤ 6 := by cases input.fractureSeverity <;> decide
  have pulse : scorePulse input.heartRateBpm ≤ 2 := by unfold scorePulse; split <;> decide
  have base := base_excess_bound input.baseExcessMmolL
  unfold score
  omega

def probabilityPercent (points : Nat) : Float :=
  (1 / (1 + (4.9 - 0.3 * Float.ofNat points).exp)) * 100

theorem original_logistic_model (points : Nat) :
    probabilityPercent points = (1 / (1 + (4.9 - 0.3 * Float.ofNat points).exp)) * 100 := by
  unfold probabilityPercent
  rfl

def interpretation (points : Nat) (probability : JsonNum) : ClinicalInterpretation :=
  let high := 16 ≤ points
  { severity := if high then .high else if points = 0 then .low else .moderate
    summary := s!"TASH {points}/28; probabilidade estimada de transfusão maciça {probability.toString}%."
    recommendationLevel := if high then .urgent else .consider
    recommendations := #[
      if high then
        "O aplicativo destaca escores a partir de 16. A equação estima 47,5% aos 16 e 55,0% aos 17 pontos. Em hemorragia grave ou choque, a decisão sobre o protocolo institucional depende da avaliação clínica imediata."
      else
        "Use o escore apenas como apoio: uma pontuação baixa não exclui hemorragia grave, e a ativação do protocolo institucional depende da apresentação clínica e dos recursos locais."
    ]
    warnings := #[
      { level := .danger
        message := "Não aguarde o cálculo para controlar o sangramento ou ativar a transfusão maciça quando clinicamente indicada. O TASH não determina transfusão sozinho; instabilidade clínica, sangramento ativo e recursos locais devem prevalecer." },
      { level := .info
        message := "Esta interface mantém o modelo original (corte de referência ≥16). O consenso internacional HEMOMAS-II 2023 sugere corte 15 para identificação precoce, enquanto o consenso brasileiro ABHH 2024 lista o TASH entre ferramentas sem definir um corte nacional; não misture essas versões." }
    ] }

theorem urgent_display_iff (points : Nat) (probability : JsonNum) :
    (interpretation points probability).recommendationLevel = .urgent ↔ 16 ≤ points := by
  by_cases high : 16 ≤ points <;> simp [interpretation, high]

private def row (label : String) (value : DisplayValue) (points : Nat)
    (unit : Option String := none) : BreakdownItem :=
  { label, value, points := some (JsonNum.ofNat points), unit }

private def yesNo (value : Bool) : DisplayValue := .str (if value then "sim" else "não")

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let probability := floatRoundedToJsonNum (probabilityPercent points) 1
  { title := "TASH"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := if 16 ≤ points then .danger else if points = 0 then .info else .warning
    metrics := some #[
      { label := "Probabilidade estimada de transfusão maciça (definição original)"
        value := .num probability, unit := some "%" },
      { label := "Faixa do escore", value := .str "0 a 28 pontos" }
    ]
    breakdown := some #[
      row "Sexo masculino" (yesNo input.male) input.male.toNat,
      row "Pressão sistólica" (.num (JsonNum.ofNat input.systolicBpMmHg)) (scoreSystolicBp input.systolicBpMmHg)
        (some "mmHg"),
      row "Hemoglobina" (.num input.hemoglobinGdl) (scoreHemoglobin input.hemoglobinGdl) (some "g/dL"),
      row "FAST positivo" (yesNo input.hasPositiveFast) (fastPoints input.hasPositiveFast),
      row "Critério de fratura" (.str input.fractureSeverity.label) input.fractureSeverity.points,
      row "Frequência cardíaca" (.num (JsonNum.ofNat input.heartRateBpm)) (scorePulse input.heartRateBpm) (some "bpm"),
      row "Base excess" (.num input.baseExcessMmolL) (scoreBaseExcess input.baseExcessMmolL) (some "mmol/L")
    ]
    interpretation := interpretation points probability
    extraFields := #[("score", Value.ofNat points), ("massiveTransfusionProbabilityPercent", .num probability)] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "score_bounded_at_twenty_eight",
      "systolic_and_pulse_cutoffs_with_hemoglobin_and_base_excess_cutoff_point_values",
      "exclusive_fracture_alternatives_and_weights",
      "urgent_display_starts_at_sixteen"
    ]
    unverifiedScope := #[
      "The original severe trauma model predicts at least ten red-cell units between emergency-department arrival and ICU admission. Applicability to a specific patient and any protocol activation require clinical judgment.",
      "Table 3 prints mg/dL for hemoglobin. The original abstract specifies g/dL, which the app uses. The original 16-point cutoff is approximate: the displayed model gives 47.5% at 16 points.",
      "Binary64 evaluation and one-decimal display rounding of the original logistic equation require runtime verification. The 2011 recalibration and thresholds from later guidance are separate."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe variáveis válidas para o TASH."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Yücel N, et al. J Trauma. 2006;60(6):1228-1237, Table 3 and logistic equation. DOI: 10.1097/01.ta.0000220386.84012.bf"
        url := "https://journals.lww.com/jtrauma/Documents/Journal%20of%20Trauma%202023.pdf"
        version := "J Trauma 2006;60:1228–1237, reprodução pelo periódico na coletânea de 2023, Tabela 3 e equação" },
      { id := "ref-2"
        citation := "Maegele M, et al. Vox Sang. 2011;100(2):231-238. DOI: 10.1111/j.1423-0410.2010.01387.x"
        url := "https://pubmed.ncbi.nlm.nih.gov/20735809/"
        version := "2011; PMID 20735809" },
      { id := "ref-3"
        citation := "HEMOMAS-II. Med Intensiva. 2023. https://www.medintensiva.org/en-multidisciplinary-consensus-document-on-management-articulo-S2173572723000784"
        url := "https://www.medintensiva.org/en-multidisciplinary-consensus-document-on-management-articulo-S2173572723000784"
        version := "2023; Med Intensiva 47(8):425–490" },
      { id := "ref-4"
        citation := "ABHH. Consenso PBM: manejo da hemorragia crítica. https://www.abhh.com.br/consenso/consenso-julho2024.pdf"
        url := "https://www.abhh.com.br/consenso/consenso-julho2024.pdf"
        version := "Julho 2024" },
      { id := "ref-5"
        citation := "De Jong A, et al. PLoS One. 2016;11(3):e0152109. https://pmc.ncbi.nlm.nih.gov/articles/PMC4807035/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC4807035/"
        version := "2016; PMC4807035" },
      { id := "ref-6"
        citation := "Annals of Blood review on massive transfusion scoring systems. https://aob.amegroups.org/article/view/6956/html"
        url := "https://aob.amegroups.org/article/view/6956/html"
        version := "Texto integral aberto consultado em 2026-11-21" }
    ]
    claims := #[
      { id := "original-score-table"
        kind := .formula
        statement := "TASH soma sete variáveis (0–28 pontos) com limites estritos de PAS, hemoglobina (g/dL), base excess (mmol/L) e frequência cardíaca; a fratura pélvica instável (6 pontos) substitui, em vez de somar, os 3 pontos da alternativa femoral."
        sources := #[{ sourceId := "ref-1", locator := "Tabela 3, Final TASH Score e texto dos resultados; unidade de hemoglobina no resumo" }, { sourceId := "ref-5", locator := "Tabela 1, faixas de cada variável e descrição clínica das fraturas" }]
        declarations := #["MedCalc.Calculators.Tash.scoreSystolicBp", "MedCalc.Calculators.Tash.scoreHemoglobin", "MedCalc.Calculators.Tash.scoreBaseExcess", "MedCalc.Calculators.Tash.scorePulse", "MedCalc.Calculators.Tash.FractureSeverity.points", "MedCalc.Calculators.Tash.score"]
        theorems := #["MedCalc.Calculators.Tash.systolic_bands", "MedCalc.Calculators.Tash.pulse_awards_two_only_above_120", "MedCalc.Calculators.Tash.score_le_twenty_eight", "MedCalc.Calculators.Tash.pelvis_awards_six_more_than_femur_or_none", "MedCalc.Calculators.Tash.hemoglobin_cutoff_values", "MedCalc.Calculators.Tash.base_excess_cutoff_values"]
        support := .sourceVerified
        notes := "Conferidos pesos da hemoglobina, excesso de bases, PAS, FC, líquido livre, fraturas e sexo. A hemoglobina é expressa em g/dL no resumo e na validação; a tabela reproduzida pelo periódico contém um rótulo mg/dL incompatível com os valores." },
      { id := "logistic-equation"
        kind := .formula
        statement := "A probabilidade estimada de transfusão maciça preserva a equação logística de 2006 P=1/(1+exp(4,9−0,3×TASH)), distinta da recalibração de 2011."
        sources := #[{ sourceId := "ref-1", locator := "Results, equação imediatamente anterior à Tabela 3, Final TASH Score" }, { sourceId := "ref-2", locator := "Resumo, recalibração com dados do registro de 2004–2007" }, { sourceId := "ref-6", locator := "Massive transfusion scoring systems, reprodução da equação de 2006" }]
        declarations := #["MedCalc.Calculators.Tash.probabilityPercent", "MedCalc.Calculators.Tash.calculate"]
        theorems := #["MedCalc.Calculators.Tash.original_logistic_model"]
        support := .sourceVerified
        notes := "A reprodução do artigo original pelo próprio periódico mostra intercepto 4,9 e coeficiente 0,3. A equação de 2006 produz 47,5% aos 16 pontos e 55,0% aos 17. Estes valores precedem a recalibração de 2011." },
      { id := "trauma-domain"
        kind := .domain
        statement := "O modelo original foi desenvolvido em trauma múltiplo/grave (TraumaRegister DGU 1993–2003) para ≥10 concentrados de hemácias entre chegada ao PS e admissão em UTI; não é extrapolado automaticamente para hemorragias não traumáticas."
        sources := #[
          { sourceId := "ref-1", locator := "Resumo PubMed (PMID 16766965), Methods e Results: registro DGU 1993–2003 e desfecho ≥10 concentrados de hemácias ER→UTI" },
          { sourceId := "ref-2", locator := "Resumo PubMed (PMID 20735809): coorte distinta de revalidação TR-DGU 2004–2007 (n=5.834)" }
        ]
        declarations := #["MedCalc.Calculators.Tash.parseInput", "MedCalc.Calculators.Tash.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 nos resumos PubMed de Yücel 2006 e Maegele 2011. As faixas numéricas de entrada são guardas operacionais do aplicativo." },
      { id := "historical-display-threshold"
        kind := .recommendation
        statement := "≥16 é sinalização visual aproximada de 50% (47,5% na equação exibida), enquanto HEMOMAS-II 2023 recomenda corte 15 (2C) para identificação precoce e o consenso ABHH 2024 cita TASH sem fixar corte nacional; o módulo não ativa protocolo automaticamente."
        sources := #[{ sourceId := "ref-1", locator := "Results, Tabela 3 e Figura 2, relação contínua entre escore e probabilidade" }, { sourceId := "ref-3", locator := "HEMOMAS-II, recomendação 2, grau 2C" }, { sourceId := "ref-4", locator := "Consenso de hemorragia crítica, escores preditivos" }]
        declarations := #["MedCalc.Calculators.Tash.interpretation", "MedCalc.Calculators.Tash.calculate"]
        theorems := #["MedCalc.Calculators.Tash.urgent_display_iff"]
        support := .projectDecision
        notes := "O aplicativo opta por realçar ≥16. A probabilidade de 2006 ainda é inferior a 50% em 16, supera 50% em 17, e o critério HEMOMAS-II é 15. A cor e o nível de atenção não iniciam transfusão." }
    ]
    publicDocs := #[
      { method := "TASH original para probabilidade histórica de transfusão maciça após trauma grave."
        population := "Trauma grave predominantemente contuso; desfecho original≥10 concentrados do PS à UTI."
        variant := "Tabela/equação 2006; não calibração 2011 ou corte 15 de HEMOMAS-II."
        calculation := "Soma 0–28: PAS<100=4/<120=1; Hb<7/9/10/11/12=8/6/4/3/2; FAST3; fratura 3 ou 6; FC>120=2; BE<−10/−6/−2=4/3/1; masculino 1. P=100/(1+exp(4,9−0,3×score))."
        thresholds := "≥16 é sinal visual de cerca de 50% no modelo, não gatilho obrigatório. Pontos de BE são estritos. Fratura pélvica 6 substitui fêmur 3 quando ambas."
        interpretation := "Nunca aguardar TASH para controlar sangramento ou ativar protocolo indicado clinicamente."
        limitations := "Equação antiga, sem calibração local. Mapeamento anatômico do runtime usa fêmur aberto/luxado ou pelve instável (confirmado em De Jong 2016 Table 1); o resumo original de 2006 cita classes AIS e o PDF original está sob paywall."
        inputs := #[
          { label := "PAS/FC", unit := "mmHg/bpm" },
          { label := "Hb", unit := "g/dL" },
          { label := "Base excess", unit := "mmol/L com sinal" },
          { label := "FAST, fratura, sexo", unit := "categorias" }
        ]
        sources := #[
          { id := "tash2006"
            reference := .evidence "ref-1" (some "Yücel N, et al. TASH-Score. J Trauma. 2006;60(6):1228–1237. DOI: 10.1097/01.ta.0000220386.84012.bf.") none
            role := "definition"
            supports := #["method", "population", "inputs", "thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 16766965) conferido: sete preditores, pesos 0–28, Hb em g/dL, BE em mmol/L e desfecho ≥10 CH ER→UTI. A coletânea do periódico inclui o texto original, a Tabela 3 e a equação." },
          { id := "dejong2016"
            reference := .evidence "ref-5" (some "De Jong A, et al. Validation of TASH Score in Obese Population. PLoS One. 2016;11(3):e0152109. PMC4807035.") none
            role := "context"
            supports := #["inputs", "calculation", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Table 1 (PMC4807035) conferida: reproduz pesos 0–28, cortes estritos de Hb, BE, PAS e FC, e os rótulos clínicos fratura pélvica clinicamente instável (6 pts) e fêmur aberto/luxado (3 pts)." },
          { id := "hemomas2023"
            reference := .evidence "ref-3" (some "Llau JV, et al. HEMOMAS-II consensus document. Med Intensiva. 2023;47(8):425–490. DOI: 10.1016/j.medine.2023.03.019.") none
            role := "context"
            supports := #["thresholds", "interpretation", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendação 2 (2C) conferida: recomenda TASH com corte 15 (preferencialmente com testes viscoelásticos) para identificação precoce no trauma." },
          { id := "abhh2024"
            reference := .evidence "ref-4" (some "ABHH. Consenso PBM: manejo da hemorragia crítica. Julho 2024.") none
            role := "context"
            supports := #["interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "PDF conferido: cita o TASH entre escores preditivos de hemorragia grave sem fixar corte nacional único." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Conferidos a equação logística e os pesos na Tabela 3 da reprodução de Yücel pelo periódico, com a tabela de validação de De Jong para as unidades e fraturas. 16 pontos correspondem a 47,5%." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 28).schema true
  { id := calculatorId
    name := "TASH (Risco de Transfusão Maciça)"
    category := "emergency-trauma"
    description := "Modelo original TASH (trauma grave) para estimar probabilidade de transfusão maciça; não substitui ativação clínica do protocolo"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Yücel N, et al. J Trauma. 2006;60(6):1228-1237, Table 3 and logistic equation. DOI: 10.1097/01.ta.0000220386.84012.bf",
      "Maegele M, et al. Vox Sang. 2011;100(2):231-238. DOI: 10.1111/j.1423-0410.2010.01387.x",
      "HEMOMAS-II. Med Intensiva. 2023. https://www.medintensiva.org/en-multidisciplinary-consensus-document-on-management-articulo-S2173572723000784",
      "ABHH. Consenso PBM: manejo da hemorragia crítica. https://www.abhh.com.br/consenso/consenso-julho2024.pdf",
      "De Jong A, et al. PLoS One. 2016;11(3):e0152109. https://pmc.ncbi.nlm.nih.gov/articles/PMC4807035/",
      "Annals of Blood review on massive transfusion scoring systems. https://aob.amegroups.org/article/view/6956/html"
    ]
    inputSchemaJson := Schema.object #[
      ("sex", Schema.stringEnum #["female", "male"]),
      ("systolicBpMmHg", pressureRange.schema true),
      ("hemoglobinGdl", hemoglobinRange.schema),
      ("hasPositiveFast", Schema.boolean),
      ("fractureSeverity", Schema.stringEnum (fractureValues.map FractureSeverity.key)),
      ("heartRateBpm", pulseRange.schema true),
      ("baseExcessMmolL", baseExcessRange.schema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema),
      ("massiveTransfusionProbabilityPercent", (NumberRange.fromNats 0 100).schema)
    ] scoreSchema
    scoreBands := #[
      { key := "zero", label := "Pontuação zero",
        shortLabel := some "Zero", min := 0, max := 0, tone := .info },
      { key := "below-highlight", label := "Abaixo do limiar de destaque",
        shortLabel := some "Abaixo", min := 1, max := 15, tone := .warning },
      { key := "highlight", label := "No limiar de destaque ou acima",
        shortLabel := some "Destaque", min := 16, max := 28, tone := .danger }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Tash
