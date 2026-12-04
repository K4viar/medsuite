module

public import MedCalc.Json

@[expose] public section

namespace MedCalc.Math

open MedCalc.Json

/-- Exact rational number `num / den` with strictly positive denominator `den > 0`. -/
structure ExactRat where
  num : Int
  den : Nat
  denPos : 0 < den

def ExactRat.ofInt (i : Int) : ExactRat :=
  { num := i, den := 1, denPos := by decide }

def ExactRat.ofNat (n : Nat) : ExactRat :=
  { num := Int.ofNat n, den := 1, denPos := by decide }

def ExactRat.ofJsonNum (n : JsonNum) : ExactRat :=
  if n.exp >= 0 then
    let v : Nat := n.mantissa * (10 ^ n.exp.toNat)
    let num : Int := if n.neg then -(Int.ofNat v) else Int.ofNat v
    { num := num, den := 1, denPos := by decide }
  else
    let d : Nat := 10 ^ n.exp.natAbs
    let num : Int := if n.neg then -(Int.ofNat n.mantissa) else Int.ofNat n.mantissa
    have hd : 0 < d := Nat.pow_pos (by decide : 0 < 10)
    { num := num, den := d, denPos := hd }

def readNonnegative (json : Value) (key : String) : Option ExactRat := do
  let value := ExactRat.ofJsonNum (← json.getNum? key)
  if value.num < 0 then none else some value

def readPositive (json : Value) (key : String) : Option ExactRat := do
  let value := ExactRat.ofJsonNum (← json.getNum? key)
  if value.num > 0 then some value else none

def ExactRat.add (a b : ExactRat) : ExactRat :=
  { num := a.num * (b.den : Int) + b.num * (a.den : Int)
  , den := a.den * b.den
  , denPos := Nat.mul_pos a.denPos b.denPos }

def ExactRat.sub (a b : ExactRat) : ExactRat :=
  { num := a.num * (b.den : Int) - b.num * (a.den : Int)
  , den := a.den * b.den
  , denPos := Nat.mul_pos a.denPos b.denPos }

def ExactRat.mul (a b : ExactRat) : ExactRat :=
  { num := a.num * b.num
  , den := a.den * b.den
  , denPos := Nat.mul_pos a.denPos b.denPos }

def ExactRat.divPosNat (a : ExactRat) (k : Nat) (hk : 0 < k) : ExactRat :=
  { num := a.num
  , den := a.den * k
  , denPos := Nat.mul_pos a.denPos hk }

def ExactRat.div? (a b : ExactRat) : Option ExactRat :=
  if positive : 0 < b.num.natAbs then
    let numerator := a.num * (b.den : Int)
    some { num := if b.num < 0 then -numerator else numerator
           den := a.den * b.num.natAbs
           denPos := Nat.mul_pos a.denPos positive }
  else none

def ExactRat.eqVal (a b : ExactRat) : Prop :=
  a.num * (b.den : Int) = b.num * (a.den : Int)

theorem ExactRat.div?_mul_of_pos (a b q : ExactRat) (positive : 0 < b.num)
    (computed : a.div? b = some q) : (q.mul b).eqVal a := by
  have magnitude : 0 < b.num.natAbs := Int.natAbs_pos.mpr (Int.ne_of_gt positive)
  simp [ExactRat.div?, magnitude, Int.not_lt.mpr (Int.le_of_lt positive)] at computed
  subst q
  have h : (b.num.natAbs : Int) = b.num := by omega
  simp [ExactRat.eqVal, ExactRat.mul, h,
    Int.mul_comm, Int.mul_left_comm, Int.mul_assoc]

def ExactRat.ltProp (a b : ExactRat) : Prop :=
  a.num * (b.den : Int) < b.num * (a.den : Int)

def ExactRat.leProp (a b : ExactRat) : Prop :=
  a.num * (b.den : Int) ≤ b.num * (a.den : Int)

def ExactRat.lt (a b : ExactRat) : Bool :=
  decide (a.num * (b.den : Int) < b.num * (a.den : Int))

def ExactRat.le (a b : ExactRat) : Bool :=
  decide (a.num * (b.den : Int) ≤ b.num * (a.den : Int))

def ExactRat.gt (a b : ExactRat) : Bool :=
  ExactRat.lt b a

def ExactRat.ge (a b : ExactRat) : Bool :=
  ExactRat.le b a

structure NumberRange where
  minimum : JsonNum
  maximum : JsonNum

def NumberRange.fromNats (minimum maximum : Nat) : NumberRange :=
  ⟨JsonNum.ofNat minimum, JsonNum.ofNat maximum⟩

def NumberRange.read (range : NumberRange) (input : Value) (key : String) : Option JsonNum := do
  let number ← input.getNum? key
  let exact := ExactRat.ofJsonNum number
  if (ExactRat.ofJsonNum range.minimum).le exact && exact.le (ExactRat.ofJsonNum range.maximum)
  then some number else none

def NumberRange.schema (range : NumberRange) (integer : Bool := false) : Value :=
  .obj #[
    ("type", .str (if integer then "integer" else "number")),
    ("minimum", .num range.minimum),
    ("maximum", .num range.maximum)
  ]

/--
Exact half-towards-+∞ rounding (`floor(q * 10^digits + 1/2)`), matching
JavaScript `Math.round(value * 10^digits)` on exact rational values.
Returns the integer scaled by `10^digits`.
-/
def ExactRat.roundScaled (q : ExactRat) (digits : Nat) : Int :=
  let factor : Int := Int.ofNat (10 ^ digits)
  let twoDen : Int := 2 * (q.den : Int)
  Int.ediv (2 * q.num * factor + (q.den : Int)) twoDen

def ExactRat.roundToJsonNum (q : ExactRat) (digits : Nat) : JsonNum :=
  JsonNum.ofScaled (q.roundScaled digits) digits

/-- IEEE-754 rounding to the nearest integer, with ties towards positive infinity.
`floor(value + 0.5)` can round the addition up even when the input is below a tie. -/
def roundFloat (value : Float) : Float :=
  let lower := value.floor
  if value - lower < 0.5 then lower else lower + 1

def roundFloatTo (value : Float) (digits : Nat) : Float :=
  let factor := Float.ofNat (10 ^ digits)
  roundFloat (value * factor) / factor

def duBoisBodySurfaceArea (heightCm weightKg : Float) : Float :=
  0.007184 * heightCm.pow 0.725 * weightKg.pow 0.425

/-- Convert a finite `Float` rounded to `digits` decimals into an exact `JsonNum` for clean formatting. -/
def floatRoundedToJsonNum (value : Float) (digits : Nat) : JsonNum :=
  let factor := Float.ofNat (10 ^ digits)
  let scaledF := roundFloat (value * factor)
  let isNeg := scaledF < 0.0
  let absF := if isNeg then -scaledF else scaledF
  let scaledNat := absF.toUInt64.toNat
  let scaledInt := if isNeg then -(Int.ofNat scaledNat) else Int.ofNat scaledNat
  JsonNum.ofScaled scaledInt digits

theorem ExactRat.lt_iff_ltProp (a b : ExactRat) : a.lt b = true ↔ a.ltProp b := by
  simp [ExactRat.lt, ExactRat.ltProp]

theorem ExactRat.le_iff_leProp (a b : ExactRat) : a.le b = true ↔ a.leProp b := by
  simp [ExactRat.le, ExactRat.leProp]

theorem ExactRat.gt_iff_ltProp (a b : ExactRat) : a.gt b = true ↔ b.ltProp a := by
  simp [ExactRat.gt, ExactRat.lt, ExactRat.ltProp]

end MedCalc.Math
