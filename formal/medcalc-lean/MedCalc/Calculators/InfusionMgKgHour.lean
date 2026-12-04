module

public import MedCalc.FloatDecimal
public import MedCalc.Types

public section

namespace MedCalc.Calculators.InfusionMgKgHour

open MedCalc.Json MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "infusao-bi-mg-kg-hour"
def clinicalVersion := "1.1.1"

def maximumWeightKg : Nat := 300
def maximumDrugAmountMg : Nat := 100000
def maximumFinalVolumeMl : Nat := 10000
def maximumDoseMgKgHour : Nat := 10000
def maximumRateMlHour : Nat := 10000

inductive Direction where
  | doseToRate (doseMgKgHour : Float)
  | rateToDose (rateMlHour : Float)

structure Input where
  direction : Direction
  weightKg : Float
  drugAmountMg : Float
  finalVolumeMl : Float

structure Conversion where
  concentrationMgMl : Float
  doseMgKgHour : Float
  rateMlHour : Float

def positiveFinite (value : Float) : Bool :=
  value.isFinite && decide (0 < value)

def positiveWithin (maximum : Nat) (value : Float) : Bool :=
  positiveFinite value && decide (value ≤ Float.ofNat maximum)

def requiredPositive (input : Value) (key : String) (maximum : Nat) : Option Float := do
  let number ← input.getNum? key
  let value := number.toFloat
  if positiveWithin maximum value then some value else none

def parseDirection (mode : String) (dose rate : Float) : Option Direction :=
  match mode with
  | "dose-to-rate" =>
    if positiveWithin maximumDoseMgKgHour dose && rate == 0 then some (.doseToRate dose) else none
  | "rate-to-dose" =>
    if positiveWithin maximumRateMlHour rate && dose == 0 then some (.rateToDose rate) else none
  | _ => none

def parseInput (input : Value) : Option Input := do
  let mode ← input.getStr? "mode"
  let dose ← input.getNum? "doseMgKgHour"
  let rate ← input.getNum? "rateMlHour"
  let direction ← parseDirection mode dose.toFloat rate.toFloat
  let weightKg ← requiredPositive input "weightKg" maximumWeightKg
  let drugAmountMg ← requiredPositive input "drugAmountMg" maximumDrugAmountMg
  let finalVolumeMl ← requiredPositive input "finalVolumeMl" maximumFinalVolumeMl
  return { direction, weightKg, drugAmountMg, finalVolumeMl }

def convert (input : Input) : Conversion :=
  let concentration := input.drugAmountMg / input.finalVolumeMl
  match input.direction with
  | .doseToRate dose =>
    ⟨concentration, dose, dose * input.weightKg / concentration⟩
  | .rateToDose rate =>
    ⟨concentration, rate * concentration / input.weightKg, rate⟩

def validConversion (values : Conversion) : Bool :=
  positiveFinite values.concentrationMgMl &&
  positiveFinite values.doseMgKgHour &&
  positiveFinite values.rateMlHour

def render (direction : Direction) (values : Conversion) : SimpleClinicalResult :=
  let concentration := formatCalculatedValue values.concentrationMgMl 3
  let dose := formatCalculatedValue values.doseMgKgHour 3
  let rate := formatCalculatedValue values.rateMlHour 2
  let (title, primaryValue, unit) :=
    match direction with
    | .doseToRate _ => ("Velocidade da infusão", rate, "mL/h")
    | .rateToDose _ => ("Dose da infusão", dose, "mg/kg/h")
  { title := title
    value := .str primaryValue
    unit := some unit
    tone := .info
    metrics := some #[
      { label := "Concentração", value := .str concentration, unit := some "mg/mL" },
      { label := "Dose", value := .str dose, unit := some "mg/kg/h" },
      { label := "Velocidade", value := .str rate, unit := some "mL/h" }
    ]
    interpretation :=
      { severity := .none
        summary := s!"Concentração {concentration} mg/mL; dose {dose} mg/kg/h; velocidade {rate} mL/h."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Confirme peso de dosagem, concentração final, dose máxima, dose cumulativa e biblioteca da bomba antes de administrar."
        ]
        warnings := #[
          { level := .caution
            message := "Conversão dimensional para infusão pediátrica; não valida indicação, dose terapêutica, titulação, estabilidade ou protocolo institucional." }
        ] }
    extraFields := #[
      ("concentrationMgMl", .num (toJsonNum values.concentrationMgMl)),
      ("doseMgKgHour", .num (toJsonNum values.doseMgKgHour)),
      ("rateMlHour", .num (toJsonNum values.rateMlHour))
    ] }

def calculate (input : Input) : Option SimpleClinicalResult :=
  let values := convert input
  if validConversion values then some (render input.direction values) else none

theorem dose_to_rate_equation (weight amount volume dose : Float) :
    convert ⟨.doseToRate dose, weight, amount, volume⟩ =
      ⟨amount / volume, dose, (dose * weight) / (amount / volume)⟩ := by rfl

theorem rate_to_dose_equation (weight amount volume rate : Float) :
    convert ⟨.rateToDose rate, weight, amount, volume⟩ =
      ⟨amount / volume, (rate * (amount / volume)) / weight, rate⟩ := by rfl

theorem worked_hourly_conversion :
    ((convert ⟨.doseToRate 2.5, 10, 50, 25⟩).rateMlHour == 12.5) = true ∧
    ((convert ⟨.rateToDose 12.5, 10, 50, 25⟩).doseMgKgHour == 2.5) = true := by decide

theorem valid_results_require_positive_finite_values (input : Input) (result : SimpleClinicalResult)
    (h : calculate input = some result) :
      positiveFinite (convert input).concentrationMgMl = true ∧
      positiveFinite (convert input).doseMgKgHour = true ∧
      positiveFinite (convert input).rateMlHour = true := by
  by_cases valid : validConversion (convert input) = true
  · simpa [validConversion, Bool.and_eq_true, and_assoc] using valid
  · simp [calculate, valid] at h

theorem rendered_primary_unit (direction : Direction) (values : Conversion) :
    (render direction values).unit =
      match direction with
      | .doseToRate _ => some "mL/h"
      | .rateToDose _ => some "mg/kg/h" := by
  cases direction <;> rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "hourly_rate_and_weight_normalized_dose_use_the_cited_dimensional_equations",
      "worked_hourly_conversion_in_both_directions",
      "invalid_numeric_results_do_not_render",
      "display_unit_corresponds_to_conversion_direction"
    ]
    unverifiedScope := #[
      "The proofs describe the executable binary64 operation order. They do not establish an error bound for its arithmetic or decimal formatting.",
      "A dimensional conversion does not establish a therapeutic dose or suggest a medication."
    ] }

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | none =>
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe peso, concentração, dose e velocidade plausíveis."
  | some valid =>
    match calculate valid with
    | none =>
      errorEnvelope calculatorId clinicalVersion "INVALID_RESULT"
        "A conversão produziu um valor não finito; revise concentração, peso e unidades."
    | some result =>
      okEnvelope calculatorId clinicalVersion verification result.toJson

def boundedNumber (positive : Bool) (maximum : Nat) : Value :=
  .obj #[
    ("type", .str "number"),
    (if positive then "exclusiveMinimum" else "minimum", Value.ofNat 0),
    ("maximum", Value.ofNat maximum)
  ]

def directionSchema (mode active inactive : String) : Value :=
  .obj #[("properties", .obj #[
    ("mode", .obj #[("const", .str mode)]),
    (active, .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]),
    (inactive, .obj #[("const", Value.ofNat 0)])
  ])]

def inputSchema : Value :=
  .obj #[
    ("type", .str "object"),
    ("required", .arr #[
      .str "mode", .str "weightKg", .str "drugAmountMg", .str "finalVolumeMl", .str "doseMgKgHour", .str "rateMlHour"
    ]),
    ("properties", .obj #[
      ("mode", Schema.stringEnum #["dose-to-rate", "rate-to-dose"]),
      ("weightKg", boundedNumber true maximumWeightKg),
      ("drugAmountMg", boundedNumber true maximumDrugAmountMg),
      ("finalVolumeMl", boundedNumber true maximumFinalVolumeMl),
      ("doseMgKgHour", boundedNumber false maximumDoseMgKgHour),
      ("rateMlHour", boundedNumber false maximumRateMlHour)
    ]),
    ("oneOf", .arr #[
      directionSchema "dose-to-rate" "doseMgKgHour" "rateMlHour",
      directionSchema "rate-to-dose" "rateMlHour" "doseMgKgHour"
    ])
  ]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "IWK Health. Continuous Infusion Rate Calculation Guide, p. 1–2. https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf"
      url := "https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf"
      version := "IWK, Continuous Infusion Rate Calculation Guide, abril de 2021" },
    { id := "reference-2"
      citation := "EBSERH/HU-UFS. Guia Farmacoterapêutico 2024–2025, cap. 13. https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
      url := "https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
      version := "Ano(s) explicitado(s) na referência: 2024, 2025" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "Com concentração em mg/mL, vazão mL/h = dose mg/kg/h × peso ÷ concentração; dose = vazão × concentração ÷ peso. Não se aplica fator 60 a uma dose já expressa por hora."
      sources := #[{ sourceId := "reference-1", locator := "p. 1, Calculate the hourly rate (mL/h) and Calculate the infusion dose" }]
      declarations := #["MedCalc.Calculators.InfusionMgKgHour.convert"]
      theorems := #["MedCalc.Calculators.InfusionMgKgHour.dose_to_rate_equation", "MedCalc.Calculators.InfusionMgKgHour.rate_to_dose_equation", "MedCalc.Calculators.InfusionMgKgHour.worked_hourly_conversion"]
      support := .sourceVerified
      notes := "O guia IWK multiplica a dose prescrita em mg/kg/h pelo peso e divide o produto pela concentração. A instrução de conversão temporal se restringe a doses por minuto ou dia. A equação inversa recupera a dose horária por kg." },
    { id := "domain-2"
      kind := .domain
      statement := "Entradas e resultados exigem positividade e finitude; a unidade principal acompanha a direção escolhida."
      sources := #[]
      declarations := #["MedCalc.Calculators.InfusionMgKgHour.parseInput", "MedCalc.Calculators.InfusionMgKgHour.validConversion", "MedCalc.Calculators.InfusionMgKgHour.render"]
      theorems := #["MedCalc.Calculators.InfusionMgKgHour.valid_results_require_positive_finite_values", "MedCalc.Calculators.InfusionMgKgHour.rendered_primary_unit"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. Os tetos de peso, quantidade, volume, dose e vazão são limites operacionais." }
  ]
  publicDocs := #[
    { toolId := some "infusao-bi-mg-kg-hour"
      method := "Conversão pediátrica bidirecional entre dose em mg/kg/h e velocidade de bomba em mL/h usando concentração final preparada."
      population := "Uso dimensional pediátrico quando peso, quantidade e volume final estão definidos. Não valida indicação nem dose do medicamento."
      variant := "Forma por hora dos exemplos IWK de infusão ponderal, sem fator 60."
      calculation := "Concentração mg/mL = quantidade/volume final. mL/h = dose mg/kg/h × peso ÷ concentração. Dose = mL/h × concentração ÷ peso."
      thresholds := "Sem thresholds terapêuticos; direção ativa >0, direção inativa zero."
      interpretation := "Conferir peso de dosagem, concentração, dose cumulativa/máxima e biblioteca da bomba."
      limitations := "Conversão apenas dimensional; não valida farmacologia pediátrica, estabilidade, renal/hepática, titulação ou protocolo local."
      inputs := #[
        { label := "Peso", unit := "kg" },
        { label := "Quantidade do fármaco", unit := "mg" },
        { label := "Volume final", unit := "mL" },
        { label := "Dose ou velocidade ativa", unit := "mg/kg/h ou mL/h" }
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
          summary := "A equação direta mg/kg/h→mL/h corresponde ao exemplo IWK em que unidade de concentração e dose já são ambas mg." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Infusão (BI) em mg/kg/h"
    category := "pharmacology-dosing-conversions"
    description := "Conversão pediátrica entre dose em mg/kg/h e velocidade da bomba de infusão em mL/h"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "IWK Health. Continuous Infusion Rate Calculation Guide, p. 1–2. https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf",
      "EBSERH/HU-UFS. Guia Farmacoterapêutico 2024–2025, cap. 13. https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
    ]
    inputSchemaJson := inputSchema
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("concentrationMgMl", Schema.number),
      ("doseMgKgHour", Schema.number),
      ("rateMlHour", Schema.number)
    ] (valueSchema := Schema.string)
    evaluate := evaluateJson }

end MedCalc.Calculators.InfusionMgKgHour
