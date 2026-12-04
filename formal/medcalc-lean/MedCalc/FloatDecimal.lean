module

public import MedCalc.Json

public section

namespace MedCalc.FloatDecimal

open MedCalc.Json

private def exactDecimal (value : Float) : JsonNum :=
  let bits := value.toBits.toNat
  let hiddenBit := 2 ^ 52
  let fraction := bits % hiddenBit
  let exponent := (bits / hiddenBit) % 2048
  let significand := if exponent == 0 then fraction else hiddenBit + fraction
  let binaryExponent : Int := Int.ofNat (max 1 exponent) - 1075
  let negative := bits ≥ 2 ^ 63
  if significand == 0 then JsonNum.ofNat 0
  else if binaryExponent < 0 then
    { neg := negative, mantissa := significand * 5 ^ binaryExponent.natAbs, exp := binaryExponent }
  else
    { neg := negative, mantissa := significand * 2 ^ binaryExponent.toNat }

private def order (value : JsonNum) : Int :=
  value.exp + Int.ofNat (Nat.repr value.mantissa).length - 1

private def roundAt (value : JsonNum) (power : Int) (tiesToEven : Bool) : Nat :=
  let shift := value.exp - power
  if shift ≥ 0 then value.mantissa * 10 ^ shift.toNat
  else
    let divisor := 10 ^ shift.natAbs
    let whole := value.mantissa / divisor
    let twiceRemainder := 2 * (value.mantissa % divisor)
    if twiceRemainder < divisor || (twiceRemainder == divisor && tiesToEven && whole % 2 == 0)
    then whole else whole + 1

private def decimalAt (value : JsonNum) (power : Int) (digits : Nat) : JsonNum :=
  { neg := value.neg, mantissa := digits, exp := power }

/-- Encode the shortest decimal that round-trips to the given finite binary64 value. -/
def toJsonNum (value : Float) : JsonNum := Id.run do
  let exact := exactDecimal value
  if exact.mantissa == 0 then return exact
  let firstPower := order exact
  for offset in [:17] do
    let power := firstPower - Int.ofNat offset
    let nearest := roundAt exact power true
    -- At a power of two, the binary64 neighbors can be unequally spaced.
    -- A second decimal candidate can round-trip even if the closest cannot.
    for coefficient in #[nearest, nearest - 1, nearest + 1] do
      let candidate := decimalAt exact power coefficient
      if candidate.toFloat == value then return candidate
  return exact

private def signText (negative : Bool) : String :=
  if negative then "-" else ""

private def formatFixed (negative : Bool) (coefficient digits : Nat) (trim : Bool) : String :=
  let raw := (Nat.repr coefficient).toList
  if digits == 0 then signText negative ++ String.ofList raw
  else
    let padded := List.replicate (digits + 1 - raw.length) '0' ++ raw
    let integerLength := padded.length - digits
    let integerPart := String.ofList (padded.take integerLength)
    let fraction := padded.drop integerLength
    let fraction := if trim then fraction.reverse.dropWhile (· == '0') |>.reverse else fraction
    signText negative ++ integerPart ++
      (if fraction.isEmpty then "" else "." ++ String.ofList fraction)

/-- Format a finite binary64 value in fixed decimal notation, breaking ties away from zero. -/
def formatFixedValue (value : Float) (digits : Nat) : String :=
  let exact := exactDecimal value
  formatFixed exact.neg (roundAt exact (-Int.ofNat digits) false) digits false

private def exponentText (value : Int) : String :=
  if value < 0 then "e-" ++ Nat.repr value.natAbs else "e+" ++ Nat.repr value.toNat

private def formatExponential (exact : JsonNum) (digits : Nat) (exponentOffset : Int := 0) : String :=
  let exponent := order exact
  let coefficient := roundAt exact (exponent - Int.ofNat digits) false
  if coefficient == 10 ^ (digits + 1) then
    formatFixed exact.neg (coefficient / 10) digits false ++ exponentText (exponent + 1 + exponentOffset)
  else
    formatFixed exact.neg coefficient digits false ++ exponentText (exponent + exponentOffset)

/-- Format finite binary64 as JavaScript exponential notation, with an optional decimal exponent shift. -/
def formatExponentialValue (value : Float) (digits : Nat) (exponentOffset : Int := 0) : String :=
  formatExponential (exactDecimal value) digits exponentOffset

private def decimalExponential (decimal : JsonNum) : String :=
  let raw := (Nat.repr decimal.mantissa).toList
  let fraction := raw.drop 1 |>.reverse.dropWhile (· == '0') |>.reverse
  let mantissa := signText decimal.neg ++ String.ofList (raw.take 1)
  if fraction.isEmpty then mantissa ++ exponentText (order decimal)
  else mantissa ++ "." ++ String.ofList fraction ++ exponentText (order decimal)

/-- Match JavaScript display notation for a number already encoded by JSON.stringify. -/
def formatInputNumber (number : JsonNum) : String :=
  if number.mantissa == 0 then "0"
  else
    let exponent := order number
    if exponent < -6 || exponent ≥ 21 then decimalExponential number
    else if number.exp < 0 then formatFixed number.neg number.mantissa number.exp.natAbs true
    else signText number.neg ++ Nat.repr (number.mantissa * 10 ^ number.exp.toNat)

/-- Match the pharmacology display contract for a finite binary64 value. -/
def formatCalculatedValue (value : Float) (preferredDecimals : Nat) : String :=
  let exact := exactDecimal value
  if exact.mantissa == 0 then "0"
  else
    let decimals := max preferredDecimals ((-value.abs.log10).ceil.toUInt64.toNat)
    if decimals > 100 then formatExponential exact (max 1 preferredDecimals)
    else if value.abs ≥ 1e21 then decimalExponential (toJsonNum value)
    else formatFixed exact.neg (roundAt exact (-Int.ofNat decimals) false) decimals true

end MedCalc.FloatDecimal
