module

public import MedCalc.FloatDecimal
public import MedCalc.Types

public section

namespace MedCalc.Calculators.DropsConversion

open MedCalc.Json MedCalc.Types

def calculatorId := "conversao-de-gotas-min-para-ml-h"
def clinicalVersion := "1.1.0"

private def maxDropsPerMinute : Nat := 1000
private def maxMlPerHour : Nat := 60000
private def maxDropFactor : Nat := 200

inductive Direction where
  | dropsToRate (dropsPerMinute : Float)
  | rateToDrops (mlPerHour : Float)

structure Input where
  direction : Direction
  dropFactorGttPerMl : Nat

def validateDirection (mode : String) (dropsPerMinute mlPerHour : Float) : Option Direction :=
  match mode with
  | "drops-to-rate" =>
    if 0 < dropsPerMinute ∧ dropsPerMinute ≤ Float.ofNat maxDropsPerMinute ∧ mlPerHour == 0 then
      some (.dropsToRate dropsPerMinute)
    else none
  | "rate-to-drops" =>
    if 0 < mlPerHour ∧ mlPerHour ≤ Float.ofNat maxMlPerHour ∧ dropsPerMinute == 0 then
      some (.rateToDrops mlPerHour)
    else none
  | _ => none

private def validateDropFactor (value : Float) : Option Nat :=
  if 1 ≤ value ∧ value ≤ Float.ofNat maxDropFactor then
    let factor := value.toUInt64.toNat
    if value == Float.ofNat factor then some factor else none
  else none

def parseInput (json : Value) : Option Input := do
  let mode ← json.getStr? "mode"
  let drops ← json.getNum? "dropsPerMinute"
  let rate ← json.getNum? "mlPerHour"
  let factor ← json.getNum? "dropFactorGttPerMl"
  let direction ← validateDirection mode drops.toFloat rate.toFloat
  let dropFactorGttPerMl ← validateDropFactor factor.toFloat
  return { direction, dropFactorGttPerMl }

structure Rates where
  dropsPerMinute : Float
  mlPerHour : Float
  mlPerMinute : Float
  deriving DecidableEq

def calculateRates (input : Input) : Rates :=
  let factor := Float.ofNat input.dropFactorGttPerMl
  let (dropsPerMinute, mlPerHour) := match input.direction with
    | .dropsToRate drops => (drops, (drops * 60) / factor)
    | .rateToDrops rate => ((rate * factor) / 60, rate)
  { dropsPerMinute, mlPerHour, mlPerMinute := mlPerHour / 60 }

private def Rates.arePositiveFinite (rates : Rates) : Bool :=
  let positiveFinite (x : Float) := x.isFinite && decide (0 < x)
  positiveFinite rates.dropsPerMinute && positiveFinite rates.mlPerHour && positiveFinite rates.mlPerMinute

private def calculate (input : Input) (rates : Rates) : SimpleClinicalResult :=
  let drops := FloatDecimal.formatCalculatedValue rates.dropsPerMinute 2
  let rate := FloatDecimal.formatCalculatedValue rates.mlPerHour 2
  let perMinute := FloatDecimal.formatCalculatedValue rates.mlPerMinute 3
  let factor := input.dropFactorGttPerMl
  let (title, value, unit, summary) := match input.direction with
    | .dropsToRate _ => ("Velocidade de infusão", rate, "mL/h",
        s!"{drops} gotas/min com equipo de {factor} gotas/mL equivale a {rate} mL/h.")
    | .rateToDrops _ => ("Gotejamento", drops, "gotas/min",
        s!"{rate} mL/h com equipo de {factor} gotas/mL equivale a {drops} gotas/min.")
  { title
    value := .str value
    unit := some unit
    tone := .info
    metrics := some #[
      { label := "Gotejamento", value := .str drops, unit := some "gotas/min" },
      { label := "Velocidade", value := .str rate, unit := some "mL/h" },
      { label := "Volume por minuto", value := .str perMinute, unit := some "mL/min" },
      { label := "Fator do equipo", value := .num (JsonNum.ofNat factor), unit := some "gotas/mL" }
    ]
    interpretation :=
      { severity := .none
        summary := summary
        recommendationLevel := .notApplicable
        recommendations := #[
          "Confirme o fator de gotas no equipo usado à beira-leito antes de ajustar a bomba ou equipo gravitacional."
        ]
        warnings := #[
          { level := .info
            message := "A conversão é dimensional; confirme o fator impresso no equipo, a prescrição, a concentração e os limites de segurança antes de administrar." }
        ] }
    extraFields := #[
      ("dropsPerMinute", .num (FloatDecimal.toJsonNum rates.dropsPerMinute)),
      ("mlPerHour", .num (FloatDecimal.toJsonNum rates.mlPerHour)),
      ("mlPerMinute", .num (FloatDecimal.toJsonNum rates.mlPerMinute))
    ] }

theorem rejects_two_nonzero_rates (mode : String) (dropsPerMinute mlPerHour : Float)
    (dropsNonzero : (dropsPerMinute == 0) = false) (rateNonzero : (mlPerHour == 0) = false) :
    validateDirection mode dropsPerMinute mlPerHour = none := by
  unfold validateDirection
  split <;> simp_all

theorem macrodrip_reference_both_directions :
    calculateRates ⟨.dropsToRate 20, 20⟩ = ⟨20, 60, 1⟩ ∧
      calculateRates ⟨.rateToDrops 60, 20⟩ = ⟨20, 60, 1⟩ := by decide

theorem microdrip_reference_both_directions :
    calculateRates ⟨.dropsToRate 60, 60⟩ = ⟨60, 60, 1⟩ ∧
      calculateRates ⟨.rateToDrops 60, 60⟩ = ⟨60, 60, 1⟩ := by decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "rejects_two_nonzero_rates",
      "macrodrip_worked_example_both_directions",
      "microdrip_worked_example_both_directions"
    ]
    unverifiedScope := #[
      "Binary64 rounding and decimal serialization require runtime verification.",
      "Clinical use requires confirmation of the equipment factor, prescription, and safety limits."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe direção, valor ativo e fator do equipo plausíveis."
  | some input =>
    let rates := calculateRates input
    if rates.arePositiveFinite then
      okEnvelope calculatorId clinicalVersion verification (calculate input rates).toJson
    else
      errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
        "A conversão produziu um valor não finito; revise as entradas."

private def numberWithMax (limit : Nat) : Value :=
  .obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0), ("maximum", Value.ofNat limit)]

private def directionSchema (mode : String) (drops rate : Value) : Value :=
  Schema.object #[
    ("mode", Schema.stringEnum #[mode]),
    ("dropsPerMinute", drops),
    ("mlPerHour", rate),
    ("dropFactorGttPerMl", .obj #[
      ("type", .str "integer"), ("minimum", Value.ofNat 1), ("maximum", Value.ofNat maxDropFactor)
    ])
  ]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Ministério da Saúde (Brasil). Fundamentos de Enfermagem (PROFAE), seção 5.4.3. https://bvsms.saude.gov.br/bvs/publicacoes/profae/fundamentos_enfermagem.pdf"
        url := "https://bvsms.saude.gov.br/bvs/publicacoes/profae/fundamentos_enfermagem.pdf"
        version := "Ministério da Saúde/Fiocruz, 2ª edição revista, 2002" },
      { id := "reference-2"
        citation := "EBSERH/HU-UFS. Guia farmacoterapêutico, 2ª ed. Equivalências, conversões, cálculo de doses e taxas de infusão. https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
        url := "https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
        version := "HU-UFS, 2ª edição, 2024–2025" }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "mL/h = gotas/min ×60/fator; gotas/min = mL/h ×fator/60, com fator em gotas/mL informado pelo usuário."
        sources := #[{ sourceId := "reference-1", locator := "§5.4.3, cálculo de gotejamento, métodos A e B e exemplo de 500 mL em 8 h" }]
        declarations := #["MedCalc.Calculators.DropsConversion.calculateRates"]
        theorems := #["MedCalc.Calculators.DropsConversion.macrodrip_reference_both_directions", "MedCalc.Calculators.DropsConversion.microdrip_reference_both_directions"]
        support := .sourceVerified
        notes := "O manual mostra o fator do equipo, o tempo em minutos e o exemplo de 21 gotas/min para 500 mL em 8 h com 20 gotas/mL. A conversão geral decorre das unidades e não pressupõe que todo equipo tenha o mesmo fator." },
      { id := "domain-1"
        kind := .domain
        statement := "A entrada exige direção única, taxa ativa e fator inteiro positivo; rejeita duas taxas ativas. O fator impresso no equipo e a prescrição continuam externos ao cálculo."
        sources := #[]
        declarations := #["MedCalc.Calculators.DropsConversion.validateDirection", "MedCalc.Calculators.DropsConversion.parseInput", "MedCalc.Calculators.DropsConversion.calculateRates"]
        theorems := #["MedCalc.Calculators.DropsConversion.rejects_two_nonzero_rates"]
        support := .projectDecision
        notes := "Decisão explícita de implementação; não representa validação clínica independente. A faixa 1–200 gotas/mL é um limite operacional, não certificação de equipamentos ou de segurança de dose." }
    ]
    publicDocs := #[
      { toolId := some "conversao-de-gotas-min-para-ml-h"
        method := "Conversão dimensional bidirecional entre gotejamento gravitacional em gotas/min e vazão em mL/h usando o fator real do equipo."
        population := "Qualquer infusão em que o fator de gotas/mL do equipo seja conhecido; não valida medicamento, concentração, indicação ou limite de vazão."
        variant := "Conversão dimensional direta com fator explícito do equipo."
        calculation := "mL/h = gotas/min ×60 ÷ fator; gotas/min = mL/h × fator ÷60. Também exibe mL/min."
        thresholds := "Sem thresholds clínicos; o fator deve ser inteiro positivo e o valor da direção inativa deve permanecer zero/vazio."
        interpretation := "Confirmar o fator impresso no equipo, a prescrição e a concentração antes de ajustar qualquer dispositivo."
        limitations := "É aritmética dimensional, não safety check de bomba ou medicamento. Fatores comuns não substituem o fator do equipo real."
        inputs := #[
          { label := "Direção", unit := "gotas→mL/h ou mL/h→gotas" },
          { label := "Valor ativo", unit := "gotas/min ou mL/h" },
          { label := "Fator do equipo", unit := "gotas/mL" }
        ]
        sources := #[
          { id := "iwkInfusion"
            reference := .publicContext "IWK Health. Continuous Infusion Rate Calculation Guide." (some "https://www.dir.iwk.nshealth.ca/Content/resources/cont_infusion_rate_cal_guide.pdf")
            role := "definition"
            supports := #["method", "inputs", "calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Exemplos de infusão por hora/minuto conferidos: taxa mL/h deriva de dose por peso dividida pela concentração, com fator 60 quando a dose é por minuto e conversão explícita mg↔mcg." }
        ]
        correspondence :=
          { status := "matched"
            summary := "A aritmética é dimensionalmente equivalente aos exemplos de taxa de infusão consultados; o produto exige explicitamente o fator do equipo." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let inactive := Value.obj #[("type", .str "number"), ("const", Value.ofNat 0)]
  let positive := Value.obj #[("type", .str "number"), ("exclusiveMinimum", Value.ofNat 0)]
  { id := calculatorId
    name := "Gotas/min ↔ mL/h"
    category := "pharmacology-dosing-conversions"
    description := "Conversão dimensional bidirecional entre gotas por minuto e mL por hora pelo fator do equipo"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Ministério da Saúde (Brasil). Fundamentos de Enfermagem (PROFAE), seção 5.4.3. https://bvsms.saude.gov.br/bvs/publicacoes/profae/fundamentos_enfermagem.pdf",
      "EBSERH/HU-UFS. Guia farmacoterapêutico, 2ª ed. Equivalências, conversões, cálculo de doses e taxas de infusão. https://ri.ufs.br/bitstream/riufs/19179/2/GuiaFarmacoterapeuticoHU-UFS-2024-2025.pdf"
    ]
    inputSchemaJson := .obj #[
      ("type", .str "object"),
      ("oneOf", .arr #[
        directionSchema "drops-to-rate" (numberWithMax maxDropsPerMinute) inactive,
        directionSchema "rate-to-drops" inactive (numberWithMax maxMlPerHour)
      ])
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("dropsPerMinute", positive), ("mlPerHour", positive), ("mlPerMinute", positive)
    ] Schema.string
    evaluate := evaluateJson }

end MedCalc.Calculators.DropsConversion
