module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.LeeVasc

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "lee-vasc"
def clinicalVersion : String := "2.0.0"
def ageRange : NumberRange := NumberRange.fromNats 18 120

structure Input where
  ageYears : Nat
  hasCoronaryArteryDisease : Bool
  hasCongestiveHeartFailure : Bool
  hasCopd : Bool
  hasCreatinineGreaterThan1Point8MgDl : Bool
  hasEverSmoked : Bool
  hasInsulinDependentDiabetes : Bool
  hasLongTermBetaBlockerTherapy : Bool
  hasPriorCabgOrPci : Bool

def parseInput (json : Value) : Option Input := do
  let age ← ageRange.read json "ageYears"
  let ageYears ← age.toInt?
  return {
    ageYears := ageYears.toNat
    hasCoronaryArteryDisease := ← json.getBool? "hasCoronaryArteryDisease"
    hasCongestiveHeartFailure := ← json.getBool? "hasCongestiveHeartFailure"
    hasCopd := ← json.getBool? "hasCopd"
    hasCreatinineGreaterThan1Point8MgDl := ← json.getBool? "hasCreatinineGreaterThan1Point8MgDl"
    hasEverSmoked := ← match json.getField? "hasEverSmoked" with
      | some (.bool answer) => some answer
      | some _ => none
      | none => if json.getBool? "isCurrentOrRecentSmoker" == some true then some true else none
    hasInsulinDependentDiabetes := ← json.getBool? "hasInsulinDependentDiabetes"
    hasLongTermBetaBlockerTherapy := ← json.getBool? "hasLongTermBetaBlockerTherapy"
    hasPriorCabgOrPci := ← json.getBool? "hasPriorCabgOrPci" }

def agePoints (age : Nat) : Nat :=
  if 80 ≤ age then 4 else if 70 ≤ age then 3 else if 60 ≤ age then 2 else 0

def priorRevascularizationWeight : Int := -1

def flagPoints (present : Bool) (weight : Int) : Int := if present then weight else 0

structure Criterion where
  label : String
  present : Bool
  weight : Int

def Criterion.points (criterion : Criterion) : Int := flagPoints criterion.present criterion.weight

def Criterion.toBreakdown (criterion : Criterion) : BreakdownItem :=
  { label := criterion.label, value := .str (if criterion.present then "sim" else "não"),
    points := some (JsonNum.ofInt criterion.points) }

def criteria (input : Input) : List Criterion :=
  [ ⟨"Doença arterial coronariana", input.hasCoronaryArteryDisease, 2⟩
  , ⟨"Insuficiência cardíaca", input.hasCongestiveHeartFailure, 2⟩
  , ⟨"DPOC", input.hasCopd, 2⟩
  , ⟨"Creatinina >1,8 mg/dL", input.hasCreatinineGreaterThan1Point8MgDl, 2⟩
  , ⟨"Tabagismo atual ou prévio", input.hasEverSmoked, 1⟩
  , ⟨"Diabetes com insulina", input.hasInsulinDependentDiabetes, 1⟩
  , ⟨"Betabloqueador crônico", input.hasLongTermBetaBlockerTherapy, 1⟩
  , ⟨"CABG/PCI prévios", input.hasPriorCabgOrPci, priorRevascularizationWeight⟩
  ]

def rawScore (input : Input) : Int := (agePoints input.ageYears : Int) + ((criteria input).map Criterion.points).sum

def score (input : Input) : Nat := (rawScore input).toNat

inductive RiskBand where
  | low | intermediate | high
  deriving DecidableEq

def RiskBand.code : RiskBand → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "baixo"
  | .intermediate => "intermediário"
  | .high => "alto"

def RiskBand.tone : RiskBand → Tone
  | .low => .success
  | .intermediate => .warning
  | .high => .danger

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .intermediate => .moderate
  | .high => .high

def classify (total : Nat) : RiskBand :=
  if total ≤ 4 then .low else if total ≤ 6 then .intermediate else .high

def historicalRiskTenths : Nat → Nat
  | 0 | 1 | 2 | 3 => 26
  | 4 => 35
  | 5 => 60
  | 6 => 66
  | 7 => 89
  | _ => 143

def historicalRiskPercent (total : Nat) : JsonNum := JsonNum.ofScaled (Int.ofNat (historicalRiskTenths total)) 1

def calculate (input : Input) : SimpleClinicalResult :=
  let total := score input
  let risk := classify total
  let percent := historicalRiskPercent total
  let age : BreakdownItem :=
    { label := "Idade", value := .num (JsonNum.ofNat input.ageYears), unit := some "anos",
      points := some (JsonNum.ofNat (agePoints input.ageYears)) }
  { title := "Lee-Vasc VSG-CRI"
    value := .num (JsonNum.ofNat total)
    unit := some "pontos"
    tone := risk.tone
    metrics := some #[{ label := "Evento cardíaco adverso intra-hospitalar", value := .num percent, unit := some "%" }]
    breakdown := some ((age :: (criteria input).map Criterion.toBreakdown).toArray)
    interpretation :=
      { severity := risk.severity
        summary := s!"Lee-Vasc/VSG-CRI {total}: risco {risk.label} de evento cardíaco adverso intra-hospitalar (~{percent.toString}%)."
        recommendationLevel := if risk == .low then .consider else .recommend
        recommendations := #[
          "Use para cirurgia vascular e integre com o procedimento planejado, urgência, capacidade funcional e avaliação perioperatória atual."
        ]
        warnings := #[
          { level := .info
            message := "O VSG-CRI foi derivado em cirurgia vascular arterial não emergencial (CEA, bypass de membro inferior, EVAR e reparo aberto de AAA infrarrenal); o endpoint foi IAM, arritmia ou insuficiência cardíaca durante a internação." },
          { level := .info
            message := "A Diretriz SBC 2024 agrupa VSG-CRI 0–4 como baixo, 5–6 como intermediário e ≥7 como alto; os percentuais exibidos seguem a tabela granular original do VSG-CRI." },
          { level := .info
            message := "Teste de estresse cardíaco anormal aparece entre os preditores da derivação, mas não recebe pontos na tabela de pontos inteiros do VSG-CRI; avalie-o separadamente conforme a diretriz perioperatória atual." }
        ] }
    extraFields := #[("score", Value.ofNat total), ("riskBand", .str risk.code),
      ("cardiacComplicationRiskPercent", .num percent)] }

theorem source_age_points (age : Nat) :
    (agePoints age = 0 ↔ age < 60) ∧
    (agePoints age = 2 ↔ 60 ≤ age ∧ age < 70) ∧
    (agePoints age = 3 ↔ 70 ≤ age ∧ age < 80) ∧
    (agePoints age = 4 ↔ 80 ≤ age) := by
  unfold agePoints
  split
  · simp_all <;> omega
  · split <;> (try split) <;> simp_all <;> omega

theorem positive_flag_bounds (present : Bool) (weight : Int) (nonnegative : 0 ≤ weight) :
    0 ≤ flagPoints present weight ∧ flagPoints present weight ≤ weight := by
  cases present <;> simp [flagPoints, nonnegative]

theorem raw_score_bounds (input : Input) : -1 ≤ rawScore input ∧ rawScore input ≤ 15 := by
  have ageBound : agePoints input.ageYears ≤ 4 := by
    unfold agePoints
    split <;> (try split) <;> (try split) <;> decide
  have priorBound : -1 ≤ flagPoints input.hasPriorCabgOrPci priorRevascularizationWeight ∧
      flagPoints input.hasPriorCabgOrPci priorRevascularizationWeight ≤ 0 := by
    cases input.hasPriorCabgOrPci <;> decide
  have := positive_flag_bounds input.hasCoronaryArteryDisease 2 (by decide)
  have := positive_flag_bounds input.hasCongestiveHeartFailure 2 (by decide)
  have := positive_flag_bounds input.hasCopd 2 (by decide)
  have := positive_flag_bounds input.hasCreatinineGreaterThan1Point8MgDl 2 (by decide)
  have := positive_flag_bounds input.hasEverSmoked 1 (by decide)
  have := positive_flag_bounds input.hasInsulinDependentDiabetes 1 (by decide)
  have := positive_flag_bounds input.hasLongTermBetaBlockerTherapy 1 (by decide)
  simp only [rawScore, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil, Criterion.points]
  omega

theorem score_le_fifteen (input : Input) : score input ≤ 15 := by
  have bounds := raw_score_bounds input
  unfold score
  omega

theorem revascularization_subtracts_one_with_floor (input : Input) :
    score { input with hasPriorCabgOrPci := true } = score { input with hasPriorCabgOrPci := false } - 1 := by
  simp only [score, rawScore, criteria, List.map_cons, List.map_nil, List.sum_cons, List.sum_nil,
    Criterion.points, flagPoints, priorRevascularizationWeight, Bool.false_eq_true, ite_true, ite_false]
  omega

theorem source_risk_bands (total : Nat) :
    (classify total = .low ↔ total ≤ 4) ∧
    (classify total = .intermediate ↔ 5 ≤ total ∧ total ≤ 6) ∧
    (classify total = .high ↔ 7 ≤ total) := by
  unfold classify
  split
  · simp_all <;> omega
  · split <;> simp_all <;> omega

theorem source_granular_percentages (total : Nat) :
    (total ≤ 3 → historicalRiskTenths total = 26) ∧
    (total = 4 → historicalRiskTenths total = 35) ∧
    (total = 5 → historicalRiskTenths total = 60) ∧
    (total = 6 → historicalRiskTenths total = 66) ∧
    (total = 7 → historicalRiskTenths total = 89) ∧
    (8 ≤ total → historicalRiskTenths total = 143) := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro low
    have possibilities : total = 0 ∨ total = 1 ∨ total = 2 ∨ total = 3 := by omega
    rcases possibilities with rfl | rfl | rfl | rfl <;> rfl
  · rintro rfl
    rfl
  · rintro rfl
    rfl
  · rintro rfl
    rfl
  · rintro rfl
    rfl
  · intro high
    obtain ⟨extra, rfl⟩ : ∃ extra, total = extra + 8 := ⟨total - 8, by omega⟩
    rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["vsg_cri_age_bins", "raw_score_minus_one_to_fifteen", "reported_score_at_most_fifteen",
      "prior_revascularization_subtracts_one_with_floor", "sbc_2024_qualitative_bands", "vsgne_granular_rate_table"]
    unverifiedScope := #[
      "The original granular rates describe nonemergent arterial vascular surgery. Individual calibration, measurement of predictors, and clinical wording are outside these proofs.",
      "The integer bedside table and SBC use creatinine above 1.8 mg/dL; Bertges 2010 describes at least 1.8 mg/dL in its derivation. The bedside table omits the stress-test predictor.",
      "The tobacco item includes prior or current use as defined in the Bertges 2010 methods.",
      "The lower score floor of zero and the acceptable age range 18–120 are retained MedCalc conventions."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe os preditores do Lee-Vasc/VSG-CRI, incluindo tabagismo atual ou em qualquer momento anterior."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Bertges DJ, et al. J Vasc Surg. 2010;52(3):674-683. DOI: 10.1016/j.jvs.2010.03.031."
      url := "https://doi.org/10.1016/j.jvs.2010.03.031"
      version := "Ano(s) explicitado(s) na referência: 2010" },
    { id := "reference-2"
      citation := "VSGNE. 2011. Risk of Adverse Cardiac Outcome by VSG-CRI Score. https://www.vqi.org/wp-content/uploads/VSGNE_Nov2011.pdf"
      url := "https://www.vqi.org/wp-content/uploads/VSGNE_Nov2011.pdf"
      version := "Ano(s) explicitado(s) na referência: 2011" },
    { id := "reference-3"
      citation := "Gualandro DM, et al. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590."
      url := "https://www.scielo.br/j/abc/a/NPrb8bhPV5J7bMDcqKT3SQr/?format=pdf&lang=en"
      version := "SBC, 2024" },
    { id := "reference-4"
      citation := "Thompson A, et al. Circulation. 2024. DOI: 10.1161/CIR.0000000000001285."
      url := "https://doi.org/10.1161/CIR.0000000000001285"
      version := "Ano(s) explicitado(s) na referência: 2024" },
    { id := "reference-5"
      citation := "Halvorsen S, et al. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270."
      url := "https://doi.org/10.1093/eurheartj/ehac270"
      version := "Ano(s) explicitado(s) na referência: 2022" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "A tabela inteira do VSG-CRI usa os pesos por idade e fatores clínicos, incluindo tabagismo atual ou prévio, creatinina >1,8 mg/dL e −1 por revascularização prévia."
      sources := #[{ sourceId := "reference-1", locator := "Bertges et al., Methods, smoking inclui uso de tabaco atual ou prévio" }, { sourceId := "reference-2", locator := "VSGNE, apresentação de 2011, página 28, variável, pontos e risco" }, { sourceId := "reference-3", locator := "SBC 2024, Tabela 6, pesos e creatinina >1,8 mg/dL" }]
      declarations := #["MedCalc.Calculators.LeeVasc.agePoints", "MedCalc.Calculators.LeeVasc.criteria", "MedCalc.Calculators.LeeVasc.rawScore", "MedCalc.Calculators.LeeVasc.score"]
      theorems := #["MedCalc.Calculators.LeeVasc.source_age_points", "MedCalc.Calculators.LeeVasc.positive_flag_bounds", "MedCalc.Calculators.LeeVasc.raw_score_bounds", "MedCalc.Calculators.LeeVasc.score_le_fifteen", "MedCalc.Calculators.LeeVasc.revascularization_subtracts_one_with_floor"]
      support := .sourceVerified
      notes := "Conferidos os pesos do escore. O item tabagismo inclui história remota. Na tabela inteira, revascularização prévia subtrai um ponto e a creatinina usa o corte estrito >1,8 mg/dL. O aplicativo mostra resultados líquidos negativos como zero, no mesmo grupo de risco de 0–3." },
    { id := "classification-2"
      kind := .classification
      statement := "As seis probabilidades históricas são mantidas separadas das faixas SBC 0–4, 5–6 e ≥7; o contexto é cirurgia vascular arterial não emergencial."
      sources := #[{ sourceId := "reference-2", locator := "VSGNE, apresentação 2011, página 28, Risk of Adverse Cardiac Outcome" }, { sourceId := "reference-3", locator := "SBC 2024, Figura central e Tabela 7, categorias do VSG-CRI" }]
      declarations := #["MedCalc.Calculators.LeeVasc.historicalRiskTenths", "MedCalc.Calculators.LeeVasc.classify", "MedCalc.Calculators.LeeVasc.calculate"]
      theorems := #["MedCalc.Calculators.LeeVasc.source_risk_bands", "MedCalc.Calculators.LeeVasc.source_granular_percentages"]
      support := .sourceVerified
      notes := "Conferidas no gráfico as seis frequências originais de complicações cardíacas (2,6, 3,5, 6,0, 6,6, 8,9 e 14,3%). A tabela brasileira agrupa 0–4, 5–6 e ≥7." }
  ]
  publicDocs := #[
    { toolId := some "lee-vasc"
      method := "VSG-CRI (Lee-Vasc) ponderado para eventos cardíacos adversos intra-hospitalares após cirurgia vascular arterial não emergencial."
      population := "Adultos em endarterectomia carotídea, bypass de MMII, EVAR ou AAA aberto infrarrenal; não genérico para cirurgia não cardíaca."
      variant := "VSG-CRI integer score com corte de creatinina >1,8, percentuais originais e bandas SBC 2024."
      calculation := "Idade 60–69=2, 70–79=3, ≥80=4; DAC/IC/DPOC/Cr>1,8=2; tabagismo/DM insulinizado/betabloqueador=1; CABG/PCI prévio=−1; total final é limitado a mínimo 0."
      thresholds := "0–3 2,6%; 4 3,5%; 5 6,0%; 6 6,6%; 7 8,9%; ≥8 14,3% no estudo original. SBC: 0–4 baixo, 5–6 intermediário, ≥7 alto."
      interpretation := "Usar no contexto vascular arterial com avaliação perioperatória atual; o percentual é da coorte original e a banda é o enquadramento SBC atual."
      limitations := "Abstract original descreve creatinina ≥1,8 enquanto tabela bedside/SBC usa >1,8; runtime usa estrito >1,8. Teste de estresse esteve na derivação mas não recebeu ponto na tabela inteira."
      inputs := #[
        { label := "Idade", unit := "anos" },
        { label := "DAC/IC/DPOC/creatinina >1,8", unit := "2 pontos cada" },
        { label := "Tabagismo atual ou prévio/DM com insulina/betabloqueador crônico", unit := "1 ponto cada" },
        { label := "CABG/PCI prévios", unit := "−1 ponto" }
      ]
      sources := #[
        { id := "vsg2010"
          reference := .publicContext "Bertges DJ, et al. VSG-CRI. J Vasc Surg. 2010;52:674–683." (some "https://pubmed.ncbi.nlm.nih.gov/20570467/")
          role := "definition"
          supports := #["method", "population", "thresholds", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-01"
          checkNote := "Coorte de 10.081 operações vasculares arteriais não emergenciais e endpoint intra-hospitalar confirmados; tabela de pontos/calibração foi corroborada pela SBC/VQI citada no projeto." },
        { id := "sbc2024"
          reference := .publicContext "Sociedade Brasileira de Cardiologia. Diretriz de Avaliação Cardiovascular Perioperatória 2024." (some "https://www.scielo.br/j/abc/a/NPrb8bhPV5J7bMDcqKT3SQr/")
          role := "context"
          supports := #["population", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Diretriz atual conferida: RCRI/AUB-HAS2 no não-cardíaco; VSG-CRI especificamente em cirurgia vascular arterial; capacidade funcional e condições instáveis permanecem separadas." }
      ]
      correspondence :=
        { status := "divergence"
          summary := "Tabela bedside, pesos, calibração e bandas correspondem às fontes selecionadas; há divergência textual entre abstract (≥1,8) e tabela/SBC (>1,8), e runtime segue a última." }
      discrepancies := #[
        { claim := "Creatinina exatamente 1,8 mg/dL é classificada igual em todas as fontes."
          observed := "Runtime/tabela bedside/SBC exigem >1,8; abstract de Bertges descreve ≥1,8."
          sources := #["vsg2010", "sbc2024"]
          nature := "Fronteira publicada conflitante."
          humanDecision := "Manter variante bedside/SBC ou definir regra institucional explicitamente." }
      ] }
  ] }

def descriptor : CalculatorDescriptor :=
  let scoreSchema := (NumberRange.fromNats 0 15).schema true
  let riskSchema := .obj #[("type", .str "number"),
    ("enum", .arr (#[0, 4, 5, 6, 7, 8].map fun total => .num (historicalRiskPercent total)))]
  let priorSchema := .obj #[("type", .str "boolean"), ("description", .str
    s!"Revascularização coronária prévia; o VSG-CRI atribui {(JsonNum.ofInt priorRevascularizationWeight).toString.replace "-" "−"} ponto.")]
  { id := calculatorId
    name := "Escore de Lee-Vasc (VSG-CRI)"
    category := "perioperative-anesthesia"
    description := "Estima eventos cardíacos adversos intra-hospitalares em cirurgia vascular arterial não emergencial pelo VSG-CRI"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Bertges DJ, et al. J Vasc Surg. 2010;52(3):674-683. DOI: 10.1016/j.jvs.2010.03.031.",
      "VSGNE. 2011. Risk of Adverse Cardiac Outcome by VSG-CRI Score. https://www.vqi.org/wp-content/uploads/VSGNE_Nov2011.pdf",
      "Gualandro DM, et al. Arq Bras Cardiol. 2024;121(9):e20240590. DOI: 10.36660/abc.20240590.",
      "Thompson A, et al. Circulation. 2024. DOI: 10.1161/CIR.0000000000001285.",
      "Halvorsen S, et al. Eur Heart J. 2022;43:3826-3924. DOI: 10.1093/eurheartj/ehac270."
    ]
    inputSchemaJson := Schema.object #[
      ("ageYears", ageRange.schema true), ("hasCoronaryArteryDisease", Schema.boolean),
      ("hasCongestiveHeartFailure", Schema.boolean), ("hasCopd", Schema.boolean),
      ("hasCreatinineGreaterThan1Point8MgDl", Schema.boolean), ("hasEverSmoked", Schema.boolean),
      ("hasInsulinDependentDiabetes", Schema.boolean), ("hasLongTermBetaBlockerTherapy", Schema.boolean),
      ("hasPriorCabgOrPci", priorSchema)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", scoreSchema), ("riskBand", Schema.stringEnum (#[RiskBand.low, .intermediate, .high].map RiskBand.code)),
      ("cardiacComplicationRiskPercent", riskSchema)
    ] scoreSchema
    scoreBands := #[
      { key := RiskBand.low.code, label := RiskBand.low.label,
        shortLabel := some "Baixo", min := 0, max := 4, tone := RiskBand.low.tone },
      { key := RiskBand.intermediate.code, label := RiskBand.intermediate.label,
        shortLabel := some "Interm.", min := 5, max := 6, tone := RiskBand.intermediate.tone },
      { key := RiskBand.high.code, label := RiskBand.high.label,
        shortLabel := some "Alto", min := 7, max := 15, tone := RiskBand.high.tone }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.LeeVasc
