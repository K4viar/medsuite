module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.ArdsOxygenation

open MedCalc.Json MedCalc.Math MedCalc.Types

def fractionRange : NumberRange := ⟨JsonNum.ofScaled 21 2, JsonNum.ofNat 1⟩
def percentRange : NumberRange := .fromNats 21 100
def pressureRange : NumberRange := .fromNats 300 760

inductive Altitude where
  | standard (meters : Option JsonNum)
  | pressureMissing (meters : JsonNum)
  | corrected (meters pressure : JsonNum)

def Altitude.pressure : Altitude → Option JsonNum
  | .corrected _ pressure => some pressure
  | _ => none

def Altitude.isProvisional : Altitude → Bool
  | .pressureMissing _ => true
  | _ => false

structure Settings where
  adult : Bool
  invasivePeepAtLeast5 : Bool
  fio2Fraction : JsonNum
  altitude : Altitude

def Settings.pressure (settings : Settings) : Option JsonNum := settings.altitude.pressure

@[expose] def readFio2Fraction (input : Value) (key : String) : Option JsonNum :=
  (fractionRange.read input key).orElse fun _ =>
    (percentRange.read input key).map fun percent => { percent with exp := percent.exp - 2 }

def readAltitude (input : Value) : Option Altitude :=
  match input.getField? "altitudeMeters", input.getField? "barometricPressureMmHg" with
  | none, none => some (.standard none)
  | some (.num meters), pressureField => do
    let pressure ← match pressureField with
      | none => some none
      | some _ => some <$> pressureRange.read input "barometricPressureMmHg"
    if (ExactRat.ofJsonNum meters).gt (.ofNat 1000) then
      return match pressure with
        | none => .pressureMissing meters
        | some localPressure => .corrected meters localPressure
    else return .standard (some meters)
  | _, _ => none

def readSettings (input : Value) : Option Settings := do
  let adult ← input.getBool? "isAdult"
  let invasivePeepAtLeast5 ← input.getBool? "isIntubatedWithPeepAtLeast5"
  let fio2Fraction ← readFio2Fraction input "fio2"
  let altitude ← readAltitude input
  return { adult, invasivePeepAtLeast5, fio2Fraction, altitude }

theorem pressure_requires_altitude_above_1000 (input : Value) (pressure : JsonNum) :
    (readAltitude input).bind Altitude.pressure = some pressure ↔
      ∃ meters, input.getNum? "altitudeMeters" = some meters ∧
        (ExactRat.ofNat 1000).ltProp (ExactRat.ofJsonNum meters) ∧
        pressureRange.read input "barometricPressureMmHg" = some pressure := by
  cases a : input.getField? "altitudeMeters" with
  | none => cases p : input.getField? "barometricPressureMmHg" <;>
      simp [readAltitude, Altitude.pressure, Value.getNum?, a, p]
  | some value =>
    cases value <;> simp [readAltitude, Value.getNum?, a]
    rename_i meters
    by_cases high : (ExactRat.ofJsonNum meters).gt (.ofNat 1000) = true <;>
      cases p : input.getField? "barometricPressureMmHg" <;>
      cases read : pressureRange.read input "barometricPressureMmHg" <;>
      simp_all [Altitude.pressure, ExactRat.gt_iff_ltProp, NumberRange.read, Value.getNum?]

theorem high_altitude_without_pressure (input : Value) (meters : JsonNum)
    (altitude : input.getField? "altitudeMeters" = some (.num meters))
    (high : (ExactRat.ofJsonNum meters).gt (.ofNat 1000) = true)
    (missing : input.getField? "barometricPressureMmHg" = none) :
    readAltitude input = some (.pressureMissing meters) := by
  simp [readAltitude, altitude, high, missing]

def inputSchema (measurement : String) (range : Value) : Value :=
  match Schema.object #[
    ("isAdult", Schema.boolean),
    (measurement, range),
    ("fio2", .obj #[("anyOf", .arr #[fractionRange.schema, percentRange.schema])]),
    ("isIntubatedWithPeepAtLeast5", Schema.boolean)
  ] #[("altitudeMeters", Schema.number), ("barometricPressureMmHg", pressureRange.schema)] with
  | .obj fields => .obj (fields.push ("dependentRequired",
      .obj #[("barometricPressureMmHg", .arr #[.str "altitudeMeters"])]))
  | schema => schema

def pediatricReason := "Esta classificação não se aplica à população pediátrica."

def altitudeLimitation :=
  "The AMIB/SBPT and international publications prescribe different altitude adjustments. Each result follows its own source. Neither formula establishes altitude-specific clinical outcomes."

def Settings.correctedFio2 (settings : Settings) : ExactRat :=
  let fraction := ExactRat.ofJsonNum settings.fio2Fraction
  match settings.pressure with
  | none => fraction
  | some pressure => fraction.mul ((ExactRat.ofJsonNum pressure).divPosNat 760 (by decide))

def Settings.altitudeLabel (settings : Settings) : String :=
  match settings.pressure with
  | none => ""
  | some pressure =>
    s!" pela AMIB/SBPT à pressão de {FloatDecimal.formatInputNumber pressure} mmHg"

def Settings.unadjusted (settings : Settings) (measurement : JsonNum) (key : String) : Array (String × Value) :=
  if settings.pressure.isNone then #[] else
    match (ExactRat.ofJsonNum measurement).div? (.ofJsonNum settings.fio2Fraction) with
    | some ratio => #[(key, .num (ratio.roundToJsonNum 1))]
    | none => #[]

def Settings.globalAltitudeRatio (settings : Settings) (measurement : JsonNum) : Option ExactRat := do
  let pressure ← settings.pressure
  let ratio ← (ExactRat.ofJsonNum measurement).div? (.ofJsonNum settings.fio2Fraction)
  return ratio.mul ((ExactRat.ofJsonNum pressure).divPosNat 760 (by decide))

theorem global_adjustment_multiplies_unadjusted_ratio (settings : Settings) (measurement pressure : JsonNum)
    (base : ExactRat) (hp : settings.pressure = some pressure)
    (hr : (ExactRat.ofJsonNum measurement).div? (.ofJsonNum settings.fio2Fraction) = some base) :
    settings.globalAltitudeRatio measurement =
      some (base.mul ((ExactRat.ofJsonNum pressure).divPosNat 760 (by decide))) := by
  simp [Settings.globalAltitudeRatio, hp, hr]

def Settings.resultFields (settings : Settings) : Array (String × Value) := #[
  ("fio2Fraction", .num settings.fio2Fraction),
  ("correctedFio2Fraction", .num (settings.correctedFio2.roundToJsonNum 18)),
  ("altitudeCorrected", .bool settings.pressure.isSome)
]

private def formatFio2 (fraction : ExactRat) : DisplayValue :=
  .str s!"{((fraction.mul (.ofNat 100)).roundToJsonNum 1).toString}%"

def Settings.fio2Metrics (settings : Settings) : Array ResultMetric :=
  let items := #[{ label := "FiO2 informada", value := formatFio2 (.ofJsonNum settings.fio2Fraction) }]
  match settings.pressure with
  | none => items
  | some pressure => items ++ #[
      { label := "Pressão barométrica", value := .num pressure, unit := some "mmHg" },
      { label := "FiO2 corrigida", value := formatFio2 settings.correctedFio2 }
    ]

def Settings.peepMetric (settings : Settings) : ResultMetric :=
  { label := "Intubado + PEEP >=5", value := .str (if settings.invasivePeepAtLeast5 then "sim" else "não") }

def noAltitudeWarning : ClinicalWarning :=
  { level := .info
    message := "O ajuste requer altitude acima de 1.000 m e pressão barométrica local. A relação está sem ajuste. Meça após pelo menos 30 minutos sem mudança de FiO2 ou fluxo." }

inductive Band where
  | severe | moderate | mild | aboveThreshold
  deriving DecidableEq

def Band.code : Band → String
  | .severe => "severe"
  | .moderate => "moderate"
  | .mild => "mild"
  | .aboveThreshold => "above-ards-threshold"

def Band.tone : Band → Tone
  | .severe => .danger
  | .moderate => .warning
  | _ => .info

def Band.severity : Band → Severity
  | .severe => .high
  | .aboveThreshold => .none
  | _ => .moderate

inductive ClassificationStatus where
  | provisional | formal | numeric
  deriving DecidableEq

def ClassificationStatus.code : ClassificationStatus → String
  | .provisional => "provisional"
  | .formal => "formal"
  | .numeric => "numeric"

def Band.classificationStatus (band : Band) (settings : Settings) : ClassificationStatus :=
  if settings.altitude.isProvisional then .provisional
  else if band != .aboveThreshold && settings.invasivePeepAtLeast5 then .formal
  else .numeric

def provisionalAltitudeSummary :=
  "faixa provisória sem ajuste. Acima de 1.000 m, informe a pressão barométrica local para classificar."

theorem missing_pressure_makes_band_provisional (band : Band) (settings : Settings) (meters : JsonNum)
    (missing : settings.altitude = .pressureMissing meters) :
    band.classificationStatus settings = .provisional := by
  simp [Band.classificationStatus, missing, Altitude.isProvisional]

def internationalComparison (ratio : Option ExactRat) (classify : ExactRat → Band) :
    Array (String × Value) :=
  match ratio with
  | none => #[]
  | some value => #[("globalDefinitionRatio", .num (value.roundToJsonNum 1)),
    ("globalDefinitionBand", .str (classify value).code)]

def internationalMetrics (ratio : Option ExactRat) (describeBand : ExactRat → String) : Array ResultMetric :=
  match ratio with
  | none => #[]
  | some value => #[
    { label := "Razão em altitude pela Definição Global", value := .num (value.roundToJsonNum 1) },
    { label := "Faixa numérica pela Definição Global", value := .str (describeBand value) }]

def resultSchema (ratioKey unadjustedKey : String) (extra : Array (String × Value) := #[]) : Value :=
  SimpleClinicalResult.schema (#[
    (ratioKey, Schema.number),
    ("fio2Fraction", Schema.number),
    ("correctedFio2Fraction", Schema.number),
    ("altitudeCorrected", Schema.boolean),
    ("classificationStatus", Schema.stringEnum (#[ClassificationStatus.provisional, .formal, .numeric].map ClassificationStatus.code)),
    ("severity", Schema.stringEnum (#[Band.severe, .moderate, .mild, .aboveThreshold].map Band.code))
  ] ++ extra) (optionalFields := #[(unadjustedKey, Schema.number), ("globalDefinitionRatio", Schema.number),
    ("globalDefinitionBand", Schema.stringEnum (#[Band.severe, .moderate, .mild, .aboveThreshold].map Band.code))])

theorem uses_brazilian_pressure_denominator (settings : Settings) (pressure : JsonNum)
    (localReading : settings.pressure = some pressure) :
    settings.correctedFio2 = (ExactRat.ofJsonNum settings.fio2Fraction).mul
      ((ExactRat.ofJsonNum pressure).divPosNat 760 (by decide)) := by
  simp [Settings.correctedFio2, localReading]

theorem formal_severity_requires_intubation_and_peep (band : Band) (settings : Settings)
    (noSupport : settings.invasivePeepAtLeast5 = false) :
    band.classificationStatus settings ≠ .formal := by
  simp [Band.classificationStatus, noSupport]
  split <;> decide

end MedCalc.ArdsOxygenation
