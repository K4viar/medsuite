module

public import MedCalc.FloatDecimal
public import MedCalc.Types

public section

namespace MedCalc.Calculators.InfusionMcgKgMin

open MedCalc.Json MedCalc.FloatDecimal MedCalc.Types

def calculatorId : String := "conversao-entre-mcg-kg-min-e-ml-h"
def clinicalVersion : String := "1.1.1"

inductive Direction where
  | doseToRate (doseMcgKgMin : Float)
  | rateToDose (rateMlH : Float)

structure Preparation where
  weightKg : Float
  drugAmountMg : Float
  finalVolumeMl : Float

structure Input where
  preparation : Preparation
  direction : Direction

def parseDirection (mode : String) (dose rate : Float) : Option Direction :=
  match mode with
  | "dose-to-rate" =>
    if 0 < dose ∧ dose ≤ 10000 ∧ (rate == 0) then some (.doseToRate dose) else none
  | "rate-to-dose" =>
    if 0 < rate ∧ rate ≤ 10000 ∧ (dose == 0) then some (.rateToDose rate) else none
  | _ => none

def Preparation.isValid (prep : Preparation) : Bool :=
  decide (0 < prep.weightKg ∧ prep.weightKg ≤ 500 ∧
    0 < prep.drugAmountMg ∧ prep.drugAmountMg ≤ 100000 ∧
    0 < prep.finalVolumeMl ∧ prep.finalVolumeMl ≤ 10000)

def parseInput (json : Value) : Option Input := do
  let mode ← json.getStr? "mode"
  let weightKg ← json.getNum? "weightKg"
  let drugAmountMg ← json.getNum? "drugAmountMg"
  let finalVolumeMl ← json.getNum? "diluentVolumeMl"
  let dose ← json.getNum? "doseMcgKgMin"
  let rate ← json.getNum? "rateMlH"
  let direction ← parseDirection mode dose.toFloat rate.toFloat
  let preparation : Preparation := ⟨weightKg.toFloat, drugAmountMg.toFloat, finalVolumeMl.toFloat⟩
  if preparation.isValid then some { preparation, direction } else none

structure RawResult where
  concentrationMcgMl : Float
  doseMcgKgMin : Float
  rateMlH : Float

def calculateRaw (input : Input) : RawResult :=
  let prep := input.preparation
  let concentration := prep.drugAmountMg * 1000 / prep.finalVolumeMl
  match input.direction with
  | .doseToRate dose => ⟨concentration, dose, dose * prep.weightKg * 60 / concentration⟩
  | .rateToDose rate => ⟨concentration, rate * concentration / (prep.weightKg * 60), rate⟩

def finitePositive (value : Float) : Bool :=
  value.isFinite && decide (0 < value)

def RawResult.isValid (raw : RawResult) : Bool :=
  finitePositive raw.concentrationMcgMl &&
  finitePositive raw.doseMcgKgMin &&
  finitePositive raw.rateMlH

def render (direction : Direction) (raw : RawResult) : SimpleClinicalResult :=
  let concentrationDisplay := formatCalculatedValue raw.concentrationMcgMl 2
  let doseDisplay := formatCalculatedValue raw.doseMcgKgMin 3
  let rateDisplay := formatCalculatedValue raw.rateMlH 2
  let (title, value, unit) := match direction with
    | .doseToRate _ => ("Velocidade da infusão", rateDisplay, "mL/h")
    | .rateToDose _ => ("Dose da infusão", doseDisplay, "mcg/kg/min")
  { title := title
    value := .str value
    unit := some unit
    tone := .info
    metrics := some #[
      { label := "Concentração", value := .str concentrationDisplay, unit := some "mcg/mL" },
      { label := "Dose", value := .str doseDisplay, unit := some "mcg/kg/min" },
      { label := "Velocidade", value := .str rateDisplay, unit := some "mL/h" }
    ]
    interpretation :=
      { severity := .none
        summary := s!"Concentração {concentrationDisplay} mcg/mL; dose {doseDisplay} mcg/kg/min; velocidade {rateDisplay} mL/h."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Confirme concentração final, peso de dosagem, dose máxima, compatibilidade e biblioteca da bomba antes de administrar."
        ]
        warnings := #[
          { level := .caution
            message := "Conversão dimensional; não valida dose terapêutica, diluição institucional, titulação ou limites do fármaco." }
        ] }
    extraFields := #[
      ("concentrationMcgMl", .num (toJsonNum raw.concentrationMcgMl)),
      ("doseMcgKgMin", .num (toJsonNum raw.doseMcgKgMin)),
      ("rateMlH", .num (toJsonNum raw.rateMlH))
    ] }

theorem dose_direction_accepts_only_active_value (dose rate : Float) :
    parseDirection "dose-to-rate" dose rate = some (.doseToRate dose) ↔
      0 < dose ∧ dose ≤ 10000 ∧ (rate == 0) = true := by
  simp [parseDirection]

theorem rate_direction_accepts_only_active_value (dose rate : Float) :
    parseDirection "rate-to-dose" dose rate = some (.rateToDose rate) ↔
      0 < rate ∧ rate ≤ 10000 ∧ (dose == 0) = true := by
  simp [parseDirection]

theorem iwk_per_minute_examples :
    ((calculateRaw ⟨⟨2, 0.006, 1⟩, .doseToRate 0.1⟩).rateMlH == 2) = true ∧
    ((calculateRaw ⟨⟨10, 3.2, 1⟩, .doseToRate 5⟩).rateMlH == 0.9375) = true := by
  decide

theorem iwk_examples_reversed :
    ((calculateRaw ⟨⟨2, 0.006, 1⟩, .rateToDose 2⟩).doseMcgKgMin == 0.1) = true ∧
    ((calculateRaw ⟨⟨10, 3.2, 1⟩, .rateToDose 0.9375⟩).doseMcgKgMin == 5) = true := by
  decide

theorem valid_result_iff_all_finite_positive (raw : RawResult) :
    raw.isValid = true ↔
      (raw.concentrationMcgMl.isFinite ∧ 0 < raw.concentrationMcgMl) ∧
      (raw.doseMcgKgMin.isFinite ∧ 0 < raw.doseMcgKgMin) ∧
      (raw.rateMlH.isFinite ∧ 0 < raw.rateMlH) := by
  simp [RawResult.isValid, finitePositive, and_assoc]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "both_directions_require_a_positive_active_value_and_zero_inactive_value",
      "iwk_per_minute_worked_examples_and_reverse_values",
      "clinical_result_requires_finite_positive_concentration_dose_and_rate"
    ]
    unverifiedScope := #[
      "The proofs cover classification of valid results and specific binary64 calculations. They do not bound rounding error or prove numerical inversion for arbitrary inputs.",
      "Dose selection, compatibility, titration, pump limits and display formatting are outside the proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe peso, concentração, dose e velocidade plausíveis."
  | some valid =>
    let raw := calculateRaw valid
    if raw.isValid then
      okEnvelope calculatorId clinicalVersion verification (render valid.direction raw).toJson
    else
      errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
        "A conversão produziu um valor não finito; revise concentração, peso e unidades."

private def positiveNumber : Array (String × Value) := #[
  ("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)
]

def inputSchemaJson : Value :=
  let bounded (maximum : Nat) : Value := .obj (positiveNumber.push ("maximum", Value.ofNat maximum))
  let common := #[
    ("weightKg", bounded 500),
    ("drugAmountMg", bounded 100000),
    ("diluentVolumeMl", bounded 10000)
  ]
  let inactive := .obj #[("type", .str "number"), ("const", Value.ofNat 0)]
  .obj #[("oneOf", .arr #[
    Schema.object (common ++ #[
      ("mode", Schema.stringEnum #["dose-to-rate"]),
      ("doseMcgKgMin", bounded 10000),
      ("rateMlH", inactive)
    ]),
    Schema.object (common ++ #[
      ("mode", Schema.stringEnum #["rate-to-dose"]),
      ("doseMcgKgMin", inactive),
      ("rateMlH", bounded 10000)
    ])
  ])]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "IWK Health. Continuous Infusion Rate Calculation Guide. https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf"
      url := "https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf"
      version := "IWK, Continuous Infusion Rate Calculation Guide, abril de 2021" },
    { id := "reference-2"
      citation := "EBSERH/HU-UFS. Guia farmacoterapêutico 2024–2025, p. 122. https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
      url := "https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
      version := "Ano(s) explicitado(s) na referência: 2024, 2025" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Converte concentração de mg/mL para mcg/mL por 1000; vazão mL/h = dose mcg/kg/min × peso ×60 ÷ concentração mcg/mL. A direção inversa usa vazão × concentração ÷(peso ×60)."
      sources := #[{ sourceId := "reference-1", locator := "Continuous Infusion Rate Calculation Guide, p. 1, Calculate the hourly rate and infusion dose" }, { sourceId := "reference-2", locator := "Cap. 13, fórmula Taxa de infusão em mcg/kg/min e suas unidades" }]
      declarations := #["MedCalc.Calculators.InfusionMcgKgMin.calculateRaw"]
      theorems := #["MedCalc.Calculators.InfusionMcgKgMin.iwk_per_minute_examples", "MedCalc.Calculators.InfusionMcgKgMin.iwk_examples_reversed"]
      support := .sourceVerified
      notes := "Conferidos os fatores 1.000 µg/mg, 60 min/h, o peso e a concentração nos dois sentidos da conversão." },
    { id := "domain-2"
      kind := .domain
      statement := "Cada direção exige somente seu valor ativo; peso, preparação e resultado devem ser positivos e finitos. Arredondamento ocorre na apresentação."
      sources := #[]
      declarations := #["MedCalc.Calculators.InfusionMcgKgMin.parseInput", "MedCalc.Calculators.InfusionMcgKgMin.Preparation.isValid", "MedCalc.Calculators.InfusionMcgKgMin.finitePositive", "MedCalc.Calculators.InfusionMcgKgMin.RawResult.isValid", "MedCalc.Calculators.InfusionMcgKgMin.render"]
      theorems := #["MedCalc.Calculators.InfusionMcgKgMin.dose_direction_accepts_only_active_value", "MedCalc.Calculators.InfusionMcgKgMin.rate_direction_accepts_only_active_value", "MedCalc.Calculators.InfusionMcgKgMin.valid_result_iff_all_finite_positive"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. Tetos técnicos não representam doses máximas ou concentrações clínicas autorizadas." }
  ]
  publicDocs := #[
    { toolId := some "conversao-entre-mcg-kg-min-e-ml-h"
      method := "Conversão bidirecional entre dose ponderal em mcg/kg/min e velocidade da bomba em mL/h a partir da concentração preparada."
      population := "Conversão dimensional para infusão contínua com peso, quantidade do fármaco e volume final conhecidos. Não determina dose terapêutica."
      variant := "Conversão dimensional com preparação em mg/mL convertida internamente para mcg/mL e fator 60 min/h."
      calculation := "Concentração mcg/mL = mg×1000/volume final. mL/h = dose×peso×60/concentração. Dose mcg/kg/min = mL/h×concentração/(peso×60)."
      thresholds := "Sem faixa terapêutica; direção ativa precisa ser positiva e a inativa deve ser zero."
      interpretation := "Confirmar peso de dosagem, concentração final, dose máxima, compatibilidade e biblioteca da bomba antes de administrar."
      limitations := "Não valida concentração institucional, estabilidade, titulação ou limites do fármaco. Erro de unidade mg/mcg produz erro de mil vezes; unidades permanecem explícitas."
      inputs := #[
        { label := "Peso de dosagem", unit := "kg" },
        { label := "Quantidade do fármaco", unit := "mg" },
        { label := "Volume final preparado", unit := "mL" },
        { label := "Dose ou velocidade ativa", unit := "mcg/kg/min ou mL/h" }
      ]
      sources := #[
        { id := "iwkInfusion"
          reference := .evidence "reference-1" (some "IWK Health. Continuous Infusion Rate Calculation Guide.") none
          role := "definition"
          supports := #["method", "inputs", "calculation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-10-01"
          checkNote := "Exemplos de infusão por hora/minuto conferidos: taxa mL/h deriva de dose por peso dividida pela concentração, com fator 60 quando a dose é por minuto e conversão explícita mg↔mcg." }
      ]
      correspondence :=
        { status := "matched"
          summary := "A cadeia de unidades coincide com os exemplos IWK de infusão por minuto, incluindo conversão mg→mcg e ×60." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Dose prescrita ↔ mL/h (mcg/kg/min)"
    category := "pharmacology-dosing-conversions"
    description := "Conversão bidirecional entre dose em mcg/kg/min e velocidade em mL/h"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "IWK Health. Continuous Infusion Rate Calculation Guide. https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf",
      "EBSERH/HU-UFS. Guia farmacoterapêutico 2024–2025, p. 122. https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
    ]
    inputSchemaJson := inputSchemaJson
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("concentrationMcgMl", .obj positiveNumber),
      ("doseMcgKgMin", .obj positiveNumber),
      ("rateMlH", .obj positiveNumber)
    ] Schema.string
    evaluate := evaluateJson }

end MedCalc.Calculators.InfusionMcgKgMin
