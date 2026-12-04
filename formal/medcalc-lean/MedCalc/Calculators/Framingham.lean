module

public import MedCalc.Math
public import MedCalc.Types

@[expose] public section

namespace MedCalc.Calculators.Framingham

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId : String := "framingham-risco-de-doenca-cardiovascular"
def clinicalVersion : String := "1.1.0"

inductive Sex where
  | male | female

def ageRange := NumberRange.fromNats 30 74
def totalCholesterolRange := NumberRange.fromNats 100 405
def hdlCholesterolRange := NumberRange.fromNats 10 120
def systolicPressureRange := NumberRange.fromNats 90 200

structure Input where
  sex : Sex
  age : JsonNum
  totalCholesterol : JsonNum
  hdlCholesterol : JsonNum
  systolicPressure : JsonNum
  treated : Bool
  smoker : Bool
  diabetes : Bool

def parseInput (json : Value) : Option Input := do
  let sex ← json.getStr? "sex"
  let sex ← match sex with
    | "male" => some Sex.male
    | "female" => some Sex.female
    | _ => none
  return {
    sex
    age := ← ageRange.read json "ageYears"
    totalCholesterol := ← totalCholesterolRange.read json "totalCholesterolMgDl"
    hdlCholesterol := ← hdlCholesterolRange.read json "hdlCholesterolMgDl"
    systolicPressure := ← systolicPressureRange.read json "systolicBpMmHg"
    treated := ← json.getBool? "isTreatedForBloodPressure"
    smoker := ← json.getBool? "isSmoker"
    diabetes := ← json.getBool? "hasDiabetes" }

structure Coefficients where
  baselineSurvival : Int
  mean : Int
  age : Int
  totalCholesterol : Int
  hdlCholesterol : Int
  systolicTreated : Int
  systolicUntreated : Int
  smoking : Int
  diabetes : Int

def coefficients : Sex → Coefficients
  | .male =>
    { baselineSurvival := 88936, mean := 2398020, age := 306117, totalCholesterol := 112370
      hdlCholesterol := -93263, systolicTreated := 199881, systolicUntreated := 193303
      smoking := 65451, diabetes := 57367 }
  | .female =>
    { baselineSurvival := 95012, mean := 2619310, age := 232888, totalCholesterol := 120904
      hdlCholesterol := -70833, systolicTreated := 282263, systolicUntreated := 276157
      smoking := 52873, diabetes := 69154 }

def Coefficients.systolic (c : Coefficients) (treated : Bool) : Int :=
  if treated then c.systolicTreated else c.systolicUntreated

def coefficientFloat (coefficient : Int) : Float :=
  (JsonNum.ofScaled coefficient 5).toFloat

def linearPredictor (input : Input) : Float :=
  let c := coefficients input.sex
  coefficientFloat c.age * input.age.toFloat.log +
    coefficientFloat c.totalCholesterol * input.totalCholesterol.toFloat.log +
    coefficientFloat c.hdlCholesterol * input.hdlCholesterol.toFloat.log +
    coefficientFloat (c.systolic input.treated) * input.systolicPressure.toFloat.log +
    (if input.smoker then coefficientFloat c.smoking else 0) +
    (if input.diabetes then coefficientFloat c.diabetes else 0)

def riskTenths (sex : Sex) (predictor : Float) : Nat :=
  let c := coefficients sex
  let relativeHazard := (predictor - coefficientFloat c.mean).exp
  let risk := (1 - (coefficientFloat c.baselineSurvival).pow relativeHazard) * 100
  (roundFloat (risk * 10)).toUInt64.toNat

inductive RiskBand where
  | low | intermediate | high
  deriving DecidableEq

def classify (tenths : Nat) : RiskBand :=
  if tenths < 100 then .low else if tenths < 200 then .intermediate else .high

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

def yesNo (answer : Bool) : DisplayValue := .str (if answer then "sim" else "não")

def calculate (input : Input) : SimpleClinicalResult :=
  let predictor := linearPredictor input
  let tenths := riskTenths input.sex predictor
  let percent := JsonNum.ofScaled (.ofNat tenths) 1
  let band := classify tenths
  let sex := match input.sex with
    | .male => "masculino"
    | .female => "feminino"
  { title := "Framingham CVD"
    value := .num percent
    unit := some "%"
    tone := band.tone
    metrics := some #[{ label := "Risco cardiovascular em 10 anos", value := .num percent, unit := some "%" }]
    breakdown := some #[
      { label := "Sexo", value := .str sex },
      { label := "Idade", value := .num input.age, unit := some "anos" },
      { label := "Colesterol total", value := .num input.totalCholesterol, unit := some "mg/dL" },
      { label := "HDL", value := .num input.hdlCholesterol, unit := some "mg/dL" },
      { label := "PAS", value := .num input.systolicPressure, unit := some "mmHg" },
      { label := "Tratamento anti-hipertensivo", value := yesNo input.treated },
      { label := "Tabagismo", value := yesNo input.smoker },
      { label := "Diabetes", value := yesNo input.diabetes } ]
    interpretation :=
      { severity := band.severity
        summary := s!"Risco Framingham 2008 de doença cardiovascular geral em 10 anos: {percent.toString}%. Faixa histórica de exibição: {band.label}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Para decisões preventivas atuais, recalcule o risco com a ferramenta indicada pela diretriz aplicável; não use esta faixa histórica como indicação isolada de terapia hipolipemiante." ]
        warnings := #[
          { level := .caution
            message := "O modelo estima doença cardiovascular geral e inclui angina, insuficiência cardíaca, doença arterial periférica e eventos cerebrovasculares. Seu percentual não é intercambiável com risco aterosclerótico pelo PREVENT-ASCVD." },
          { level := .info
            message := "A SBC 2025 prioriza PREVENT e usa <5%, 5 a <20% e ≥20% antes de agravantes; a ACC/AHA 2026 usa PREVENT-ASCVD com <3%, 3 a <5%, 5 a <10% e ≥10%. Nenhum desses cortes deve ser aplicado ao percentual Framingham mostrado aqui." } ] }
    extraFields := #[("riskPercent", .num percent), ("riskBand", .str band.code),
      ("linearPredictor", .num (floatRoundedToJsonNum predictor 3))] }

theorem exact_cox_terms (sex : Sex) :
    let c := coefficients sex
    (0 < c.baselineSurvival ∧ c.baselineSurvival < 100000) ∧ c.hdlCholesterol < 0 ∧
    (0 < c.systolic false ∧ c.systolic false < c.systolic true) ∧
    0 < c.smoking ∧ 0 < c.diabetes := by
  cases sex <;> decide

theorem historical_display_bands (tenths : Nat) :
    (classify tenths = .low ↔ tenths ≤ 99) ∧
    (classify tenths = .intermediate ↔ 100 ≤ tenths ∧ tenths ≤ 199) ∧
    (classify tenths = .high ↔ 200 ≤ tenths) := by
  by_cases low : tenths < 100 <;> by_cases middle : tenths < 200 <;>
    simp [classify, low, middle] <;> omega

theorem no_standalone_treatment_recommendation (input : Input) :
    (calculate input).interpretation.recommendationLevel = .notApplicable := rfl

theorem parsed_age_is_between_thirty_and_seventy_four (json : Value) (input : Input)
    (parsed : parseInput json = some input) :
    (ExactRat.ofNat 30).leProp (ExactRat.ofJsonNum input.age) ∧
      (ExactRat.ofJsonNum input.age).leProp (.ofNat 74) := by
  have ageRead : ageRange.read json "ageYears" = some input.age := by
    simp only [parseInput, Option.bind_eq_bind, Option.bind_eq_some_iff] at parsed
    obtain ⟨_, _, selected⟩ := parsed
    split at selected <;> simp only [Option.bind_some, Option.bind_none, Option.bind_eq_some_iff,
      Option.pure_def, Option.some.injEq] at selected
    all_goals first | contradiction |
      obtain ⟨age, ageRead, _, _, _, _, _, _, _, _, _, _, _, _, rfl⟩ := selected
      exact ageRead
  cases provided : json.getNum? "ageYears" with
  | none => simp [NumberRange.read, provided] at ageRead
  | some measured =>
    simp [NumberRange.read, provided] at ageRead
    obtain ⟨⟨lower, upper⟩, same⟩ := ageRead
    rw [← same]
    exact ⟨(ExactRat.le_iff_leProp _ _).mp lower, (ExactRat.le_iff_leProp _ _).mp upper⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["parsed_age_is_between_thirty_and_seventy_four", "exact_cox_coefficient_signs_and_treated_pressure_ordering",
      "historical_display_bands_after_rounding", "no_standalone_treatment_recommendation"]
    unverifiedScope := #[
      "D'Agostino 2008 Cox model for first general CVD in primary prevention, ages 30–74. This broad outcome includes heart failure and differs from PREVENT-ASCVD. PREVENT thresholds are contextual references only.",
      "Both runtimes use binary64 log, exp and power. Their approximation error and last-bit agreement near ties are not formalized. Display risk uses one decimal place and the linear predictor uses three, with midpoint ties towards positive infinity.",
      "Published worked examples and historical band thresholds can be checked independently. Calibration in contemporary or non-Framingham cohorts is outside the formal scope."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe fatores de risco válidos para Framingham 2008."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "D'Agostino RB Sr, et al. Circulation. 2008;117(6):743-753. DOI: 10.1161/CIRCULATIONAHA.107.699579. Table 2 and Appendix."
      url := "https://doi.org/10.1161/CIRCULATIONAHA.107.699579"
      version := "Ano(s) explicitado(s) na referência: 2008" },
    { id := "reference-2"
      citation := "Framingham Heart Study. Cardiovascular Disease (10-year risk), laboratory General CVD risk profile."
      url := "https://www.framinghamheartstudy.org/fhs-for-researchers/fhs-risk-functions/cardiovascular-disease-10-year-risk/"
      version := "General CVD laboratory model, D’Agostino 2008; página consultada em 2026-11-21" },
    { id := "reference-3"
      citation := "Rached FH, et al. SBC Dislipidemias 2025. DOI: 10.36660/abc.20250640. Tabela 4.1."
      url := "https://doi.org/10.36660/abc.20250640"
      version := "Ano(s) explicitado(s) na referência: 2025" },
    { id := "reference-4"
      citation := "Blumenthal RS, et al. ACC/AHA Management of Dyslipidemia 2026. DOI: 10.1016/j.jacc.2025.11.016."
      url := "https://doi.org/10.1016/j.jacc.2025.11.016"
      version := "Ano(s) explicitado(s) na referência: 2026, 2025" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "O risco General CVD laboratorial de 2008 usa os coeficientes de Cox específicos por sexo, logaritmos de idade, colesterol e pressão, tratamento anti-hipertensivo, tabagismo e diabetes; S0 e médias são próprios de cada sexo."
      sources := #[{ sourceId := "reference-2", locator := "Regression Coefficients and Hazard Ratios – Primary Model; fórmula do risco e médias" }]
      declarations := #["MedCalc.Calculators.Framingham.coefficients", "MedCalc.Calculators.Framingham.Coefficients.systolic", "MedCalc.Calculators.Framingham.linearPredictor", "MedCalc.Calculators.Framingham.riskTenths"]
      theorems := #["MedCalc.Calculators.Framingham.exact_cox_terms"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21: Página oficial do Framingham Heart Study: comparados coeficientes, sobrevida basal e médias com o módulo. O teorema vinculado trata os termos exatos; não certifica o erro numérico das funções Float." },
    { id := "domain-2"
      kind := .domain
      statement := "O modelo laboratorial foi derivado para pessoas de 30–74 anos sem doença cardiovascular prévia."
      sources := #[{ sourceId := "reference-2", locator := "Population of interest; Predictors" }]
      declarations := #["MedCalc.Calculators.Framingham.ageRange", "MedCalc.Calculators.Framingham.parseInput", "MedCalc.Calculators.Framingham.calculate"]
      theorems := #["MedCalc.Calculators.Framingham.parsed_age_is_between_thirty_and_seventy_four"]
      support := .sourceVerified
      notes := "Toda idade aceita pelo formulário está no intervalo fechado de 30 a 74 anos. A ausência de doença cardiovascular prévia é condição da população de derivação e deve ser confirmada clinicamente. Os demais limites numéricos do formulário são operacionais." },
    { id := "classification-3"
      kind := .classification
      statement := "As faixas visuais históricas usam 10% e 20%; o resultado não determina uma meta lipídica ou tratamento isoladamente."
      sources := #[]
      declarations := #["MedCalc.Calculators.Framingham.classify", "MedCalc.Calculators.Framingham.calculate"]
      theorems := #["MedCalc.Calculators.Framingham.historical_display_bands", "MedCalc.Calculators.Framingham.no_standalone_treatment_recommendation"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. Conservar a identificação do modelo de 2008; diretrizes contemporâneas usam outras vias de prevenção." }
  ]
  publicDocs := #[
    { toolId := some "framingham-risco-de-doenca-cardiovascular"
      method := "Equação de Cox Framingham 2008 para DCV geral em 10 anos."
      population := "Prevenção primária em adultos de 30–74 anos sem DCV prévia; o schema não pergunta doença prévia."
      variant := "Framingham 2008 com lipídios; não é escore por IMC ou PREVENT."
      calculation := "Risco = 100 × [1 − S0^exp(L − m)], com L somando coeficientes × ln(idade, CT, HDL, PAS) e termos binários. Homens: S0 = 0,88936; m = 23,9802; coeficientes idade/CT/HDL = 3,06117/1,1237/−0,93263; PAS tratada/não tratada = 1,99881/1,93303; fumo = 0,65451; DM = 0,57367. Mulheres: S0 = 0,95012; m = 26,1931; idade/CT/HDL = 2,32888/1,20904/−0,70833; PAS = 2,82263/2,76157; fumo = 0,52873; DM = 0,69154."
      thresholds := "Faixas históricas <10%, 10 a <20% e ≥20%. A classificação usa o percentual já arredondado para uma casa decimal."
      interpretation := "Percentual de DCV geral, não apenas infarto/AVC aterosclerótico; sem recomendação terapêutica automática."
      limitations := "Não intercambiar com PREVENT-ASCVD nem aplicar os cortes desse modelo. Não extrapolar 30–74 anos; população e terapias atuais podem alterar calibração."
      inputs := #[
        { label := "Idade e sexo", unit := "anos; masculino/feminino" },
        { label := "Colesterol total e HDL", unit := "mg/dL" },
        { label := "PAS", unit := "mmHg" },
        { label := "Tratamento anti-hipertensivo, tabagismo e diabetes", unit := "sim/não" }
      ]
      sources := #[
        { id := "official-fhs"
          reference := .evidence "reference-2" (some "Framingham Heart Study. General Cardiovascular Disease, 10-year risk.") none
          role := "definition"
          supports := #["calculation", "thresholds", "interpretation", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabela multivariável laboratorial por sexo, coeficientes, médias e sobrevidas basais." },
        { id := "dagostino2008"
          reference := .publicContext "D’Agostino RB Sr, et al. Circulation. 2008;117:743–753." (some "https://pubmed.ncbi.nlm.nih.gov/18212285/")
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-10-02"
          checkNote := "Resumo primário conferido: participantes livres de DCV, 30–74 anos, modelo Cox específico por sexo e preditores. Os coeficientes são disponibilizados integralmente pelo estudo Framingham." }
      ]
      correspondence :=
        { status := "matched"
          summary := "O núcleo usa o modelo laboratorial de risco cardiovascular geral em dez anos por sexo, com sobrevidas basais de 0,88936 e 0,95012." } }
  ] }

def descriptor : CalculatorDescriptor :=
  let bands : Array RiskBand := #[.low, .intermediate, .high]
  let percentSchema := (NumberRange.fromNats 0 100).schema
  { id := calculatorId
    name := "Escore de Framingham"
    category := "cardiovascular"
    description := "Estima risco histórico de doença cardiovascular geral em 10 anos pelo modelo Framingham 2008"
    clinicalVersion
    references := #[
      "D'Agostino RB Sr, et al. Circulation. 2008;117(6):743-753. DOI: 10.1161/CIRCULATIONAHA.107.699579. Table 2 and Appendix.",
      "Framingham Heart Study. Cardiovascular Disease (10-year risk), laboratory General CVD risk profile.",
      "Rached FH, et al. SBC Dislipidemias 2025. DOI: 10.36660/abc.20250640. Tabela 4.1.",
      "Blumenthal RS, et al. ACC/AHA Management of Dyslipidemia 2026. DOI: 10.1016/j.jacc.2025.11.016."
    ]
    verification
    inputSchemaJson := Schema.object #[
      ("sex", Schema.stringEnum #["male", "female"]),
      ("ageYears", ageRange.schema),
      ("totalCholesterolMgDl", totalCholesterolRange.schema),
      ("hdlCholesterolMgDl", hdlCholesterolRange.schema),
      ("systolicBpMmHg", systolicPressureRange.schema),
      ("isTreatedForBloodPressure", Schema.boolean),
      ("isSmoker", Schema.boolean),
      ("hasDiabetes", Schema.boolean) ]
    resultSchemaJson := SimpleClinicalResult.schema #[("riskPercent", percentSchema),
      ("riskBand", Schema.stringEnum (bands.map RiskBand.code)), ("linearPredictor", Schema.number)] percentSchema
    evaluate := evaluateJson }

end MedCalc.Calculators.Framingham
