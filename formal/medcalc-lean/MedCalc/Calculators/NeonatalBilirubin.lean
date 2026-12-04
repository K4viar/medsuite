module

public import MedCalc.Types
public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Calculators.NeonatalBilirubinData

public section

namespace MedCalc.Calculators.NeonatalBilirubin

open MedCalc.Json MedCalc.Math MedCalc.Types

attribute [local simp] okEnvelope_getBool_ok errorEnvelope_getBool_ok

def calculatorId : String := "neonatal-bilirubin"
def clinicalVersion : String := "0.3.1"

private def minimumGa : Nat := 22
private def maximumGa : Nat := 45
private def termTableGa : Nat := 35
private def aapMinimumHours : Nat := 1
private def maximumAgeHours : Nat := 359
private def maximumBilirubin : Nat := 60
private def bhutaniMinimumHours : Nat := 18
private def bhutaniMaximumHours : Nat := 72
private def sbpTermMinimumHours : Nat := 24
private def sbpMaximumHours : Nat := 168

inductive Protocol where
  | aap
  | sbp
  | bhutani
  deriving DecidableEq

def Protocol.toString : Protocol → String
  | .aap => "aap"
  | .sbp => "sbp"
  | .bhutani => "bhutani"

private def Protocol.parse : String → Option Protocol
  | "aap" => some .aap
  | "sbp" => some .sbp
  | "bhutani" => some .bhutani
  | _ => none

inductive Risk where
  | noRisk
  | present
  deriving DecidableEq

private def Risk.parse : String → Option Risk
  | "noRisk" => some .noRisk
  | "risk" => some .present
  | _ => none

private def Risk.key : Risk → String
  | .noRisk => "noRisk"
  | .present => "risk"

private def aapRiskFactors := #["isoimmune", "sepsis", "albumin", "instability"]
private def sbpRiskFactors := #["isoimmune", "lethargy", "albumin"]
private def sbpPretermFactors := #["hemolysis", "lowAlbumin", "rapidRise", "clinicalInstability"]

def classifyRiskFactors (anyPresent confirmedAbsent : Bool) : Option Risk :=
  if anyPresent then some .present else if confirmedAbsent then some .noRisk else none

theorem positive_risk_takes_precedence (confirmedAbsent : Bool) :
    classifyRiskFactors true confirmedAbsent = some .present := by simp [classifyRiskFactors]

theorem negative_risk_requires_confirmation (anyPresent confirmedAbsent : Bool) :
    classifyRiskFactors anyPresent confirmedAbsent = some .noRisk ↔
      anyPresent = false ∧ confirmedAbsent = true := by
  cases anyPresent <;> cases confirmedAbsent <;> simp [classifyRiskFactors]

private inductive RiskError where
  | invalid | needsConfirmation

private structure RiskSelection where
  group : Risk
  fromFactors : Bool

private def readRiskEvidence (factors : Array String) (evidence : Value) : Option (Option Risk) := do
  let answers ← evidence.getField? "factors"
  let confirmedAbsent ← evidence.getBool? "confirmedAbsent"
  let flags ← factors.mapM (fun factor => answers.getBool? factor)
  return classifyRiskFactors (flags.any id) confirmedAbsent

private def readRisk (protocol : Protocol) (input : Value) : Except RiskError RiskSelection := do
  match input.getField? "risk" with
  | some (.str key) =>
    let some group := Risk.parse key | throw .invalid
    return ⟨group, false⟩
  | some evidence =>
    let factors ← match protocol with
      | .aap => pure aapRiskFactors
      | .sbp => pure (if (input.getInt? "ga").any (· < 35) then sbpPretermFactors else sbpRiskFactors)
      | .bhutani => throw .invalid
    match readRiskEvidence factors evidence with
    | some (some group) => return ⟨group, true⟩
    | some none => throw .needsConfirmation
    | none => throw .invalid
  | none => throw .invalid

private def RiskSelection.outputFields (selection : RiskSelection) : Array (String × Value) :=
  if selection.fromFactors then #[("risk", .str selection.group.key)] else #[]

inductive MeasureType where
  | bst
  | btc
  deriving DecidableEq

private def MeasureType.parse : String → Option MeasureType
  | "bst" => some .bst
  | "btc" => some .btc
  | _ => none

private def MeasureType.toString : MeasureType → String
  | .bst => "bst"
  | .btc => "btc"

private def thresholdValue (tenths : Nat) : Float := Float.ofNat tenths / 10

def roundThresholdRatio (numerator denominator : Nat) : Nat :=
  (2 * numerator + denominator) / (2 * denominator)

theorem threshold_rounding_within_half (n d : Nat) (positive : 0 < d) :
    (2 * d) * roundThresholdRatio n d ≤ 2 * n + d ∧
    2 * n < (2 * d) * roundThresholdRatio n d + d := by
  have remainder := Nat.mod_lt (2 * n + d) (show 0 < 2 * d by omega)
  have split := Nat.mod_add_div (2 * n + d) (2 * d)
  unfold roundThresholdRatio
  omega

def linearInterpolateScaled (age : ExactRat) (lower upper : ThresholdPoint) : Nat :=
  if lower.tenths == upper.tenths || upper.hour ≤ lower.hour then lower.tenths else
  let den := age.den * (upper.hour - lower.hour)
  let elapsed := age.num - Int.ofNat (lower.hour * age.den)
  let num := Int.ofNat (lower.tenths * den) + elapsed * (Int.ofNat upper.tenths - lower.tenths)
  roundThresholdRatio num.toNat den

def atHour (age : ExactRat) (hour : Nat) : Bool := age.num == Int.ofNat (hour * age.den)

theorem equal_adjacent_values_remain_constant (age : ExactRat) (lower upper : ThresholdPoint)
    (same : lower.tenths = upper.tenths) : linearInterpolateScaled age lower upper = lower.tenths := by
  simp [linearInterpolateScaled, same]

def segmentThreshold (age : ExactRat) (lower upper : ThresholdPoint) : Nat :=
  if atHour age lower.hour then lower.tenths
  else if atHour age upper.hour then upper.tenths
  else linearInterpolateScaled age lower upper

theorem exact_lower_knot_uses_published_value (age : ExactRat) (lower upper : ThresholdPoint)
    (lowerKnot : (atHour age lower.hour) = true) :
    segmentThreshold age lower upper = lower.tenths := by
  simp [segmentThreshold, lowerKnot]

theorem exact_upper_knot_uses_published_value (age : ExactRat) (lower upper : ThresholdPoint)
    (notLower : (atHour age lower.hour) = false) (upperKnot : (atHour age upper.hour) = true) :
    segmentThreshold age lower upper = upper.tenths := by
  simp [segmentThreshold, notLower, upperKnot]

def adjacentThreshold (age : ExactRat) (first : ThresholdPoint) : List ThresholdPoint → Nat
  | [] => first.tenths
  | next :: remaining =>
    if age.le (.ofNat next.hour) then segmentThreshold age first next
    else adjacentThreshold age next remaining

theorem between_adjacent_knots_uses_interpolation (age : ExactRat) (lower upper : ThresholdPoint)
    (rest : List ThresholdPoint) (beforeUpper : age.le (.ofNat upper.hour))
    (notLower : (atHour age lower.hour) = false) (notUpper : (atHour age upper.hour) = false) :
    adjacentThreshold age lower (upper :: rest) = linearInterpolateScaled age lower upper := by
  simp [adjacentThreshold, segmentThreshold, beforeUpper, notLower, notUpper]

def thresholdAt (curve : Curve) (age : ExactRat) : Option Nat :=
  match curve[0]? with
  | none => none
  | some first =>
    if age.lt (.ofNat first.hour) then none
    else if atHour age first.hour then some first.tenths
    else if let some last := curve.back? then
      if age.ge (.ofNat last.hour) then some last.tenths
      else some (adjacentThreshold age first (curve.toList.drop 1))
    else none

theorem no_threshold_before_first_knot (curve : Curve) (age : ExactRat) (first : ThresholdPoint)
    (firstKnot : curve[0]? = some first) (beforeFirst : age.lt (.ofNat first.hour)) :
    thresholdAt curve age = none := by
  simp [thresholdAt, firstKnot, beforeFirst]

private theorem lookup_prefix_before_listed_hour (target first : ThresholdPoint)
    (prior later : List ThresholdPoint) (firstBefore : first.hour < target.hour)
    (preceding : ∀ p ∈ prior, p.hour < target.hour) :
    adjacentThreshold (.ofNat target.hour) first (prior ++ target :: later) = target.tenths := by
  induction prior generalizing first with
  | nil =>
    have distinct : (target.hour : Int) ≠ (first.hour : Int) := by omega
    simp [adjacentThreshold, segmentThreshold, atHour, ExactRat.ofNat, ExactRat.le, distinct]
  | cons next rest ih =>
    have earlier := preceding next (by simp)
    have past : ¬target.hour ≤ next.hour := Nat.not_le.mpr earlier
    have remaining : ∀ p ∈ rest, p.hour < target.hour := fun p mem => preceding p (by simp [mem])
    simp [adjacentThreshold, ExactRat.le, ExactRat.ofNat, past]
    exact ih next earlier remaining

theorem threshold_at_first_tabulated_hour (curve : Curve) (first : ThresholdPoint)
    (firstKnot : curve[0]? = some first) :
    thresholdAt curve (.ofNat first.hour) = some first.tenths := by
  simp [thresholdAt, firstKnot, ExactRat.lt, ExactRat.ofNat, atHour]

theorem threshold_from_last_tabulated_hour (curve : Curve) (first last : ThresholdPoint) (hour : Nat)
    (firstKnot : curve[0]? = some first) (lastKnot : curve.back? = some last)
    (distinctHours : first.hour < last.hour) (onPlateau : last.hour ≤ hour) :
    thresholdAt curve (.ofNat hour) = some last.tenths := by
  have notBefore : ¬hour < first.hour := by omega
  have unequal : (hour : Int) ≠ (first.hour : Int) := by omega
  simp [thresholdAt, firstKnot, lastKnot, atHour, ExactRat.ofNat, ExactRat.lt, ExactRat.ge,
    ExactRat.le, notBefore, unequal, onPlateau]

theorem threshold_at_tabulated_interior_hour (curve : Curve) (first target last : ThresholdPoint)
    (prior later : List ThresholdPoint)
    (firstKnot : curve[0]? = some first) (lastKnot : curve.back? = some last)
    (position : curve.toList.drop 1 = prior ++ target :: later)
    (firstBefore : first.hour < target.hour) (lastAfter : target.hour < last.hour)
    (preceding : ∀ p ∈ prior, p.hour < target.hour) :
    thresholdAt curve (.ofNat target.hour) = some target.tenths := by
  have ne : (target.hour : Int) ≠ (first.hour : Int) := by omega
  have pastFirst : ¬target.hour < first.hour := Nat.not_lt.mpr (Nat.le_of_lt firstBefore)
  have beforeLast : ¬last.hour ≤ target.hour := Nat.not_le.mpr lastAfter
  simp [thresholdAt, firstKnot, lastKnot, ExactRat.lt, ExactRat.ge, ExactRat.le, ExactRat.ofNat,
    atHour, ne, pastFirst, beforeLast, position]
  exact lookup_prefix_before_listed_hour target first prior later firstBefore preceding

def Curve.hasOrderedHours (curve : Curve) : Prop :=
  ∀ (i j : Fin curve.size), i.val < j.val → curve[i].hour < curve[j].hour

set_option maxHeartbeats 650000 in
theorem ordered_chart_knot_matches_evaluation (curve : Curve) (ordered : curve.hasOrderedHours)
    (i : Fin curve.size) :
    thresholdAt curve (.ofNat curve[i].hour) = some curve[i].tenths := by
  let first : Fin curve.size := ⟨0, by have := i.isLt; omega⟩
  let last : Fin curve.size := ⟨curve.size - 1, by have := i.isLt; omega⟩
  have firstKnot : curve[0]? = some curve[first] := by simp [first]
  have lastKnot : curve.back? = some curve[last] := by
    have lastIndex : curve.size - 1 < curve.size := last.isLt
    simp [Array.back?_eq_getElem?, last, lastIndex]
  by_cases atFirst : i.val = 0
  · have same : i = first := Fin.ext atFirst
    simpa [same] using threshold_at_first_tabulated_hour curve curve[first] firstKnot
  by_cases atLast : i.val = curve.size - 1
  · have same : i = last := Fin.ext atLast
    have before : first.val < last.val := by simp [first, last]; omega
    rw [same]
    exact threshold_from_last_tabulated_hour curve curve[first] curve[last] _ firstKnot lastKnot
      (ordered _ _ before) (Nat.le_refl _)
  let tail := curve.toList.drop 1
  have index : i.val - 1 < tail.length := by simp [tail]; have := i.isLt; omega
  have position : tail = tail.take (i.val - 1) ++ curve[i] :: tail.drop (i.val - 1 + 1) := by
    conv => lhs; rw [← List.take_append_drop (i.val - 1) tail, List.drop_eq_getElem_cons index]
    have indexEq : (i.val - 1) + 1 = i.val := by omega
    simp [tail, indexEq]
  apply threshold_at_tabulated_interior_hour curve curve[first] curve[i] curve[last]
    (tail.take (i.val - 1)) (tail.drop (i.val - 1 + 1)) firstKnot lastKnot position
  · exact ordered first i (by simp [first]; omega)
  · exact ordered i last (by simp [last]; have := i.isLt; omega)
  · intro previous mem
    obtain ⟨j, jBound, cell⟩ := List.mem_iff_getElem.mp mem
    have small : j < i.val - 1 := by simpa [List.length_take] using (Nat.lt_of_lt_of_le jBound
      (List.length_take_le (i.val - 1) tail))
    have bound : 1 + j < curve.size := by have := i.isLt; omega
    let previousIndex : Fin curve.size := ⟨1 + j, bound⟩
    have identity : curve[previousIndex] = previous := by simpa [tail, previousIndex, Nat.add_comm] using cell
    rw [← identity]
    exact ordered previousIndex i (by simp [previousIndex]; omega)

theorem hourly_curves_are_ordered (values : Array Nat) : (hourly values).hasOrderedHours := by
  intro i j before
  change (hourly values)[i.val].hour < (hourly values)[j.val].hour
  simpa [hourly] using Nat.succ_lt_succ before

structure TherapyCurves where
  phototherapy : Curve
  exchange : Curve

private def pickAap (table : Array (Nat × Curve)) (ga : Nat) : Option Curve := do
  let last ← table.back?
  let (_, curve) ← table.find? (fun (week, _) => week == min ga last.1)
  return curve

private theorem hourly_table_curves_are_ordered (table : Array (Nat × Curve))
    (hours : ∀ row ∈ table, row.2.hasOrderedHours) (ga : Nat) (curve : Curve)
    (selected : pickAap table ga = some curve) : curve.hasOrderedHours := by
  unfold pickAap at selected
  cases last : table.back? with
  | none => simp [last] at selected
  | some lastRow =>
    cases found : table.find? (fun row => row.1 == min ga lastRow.1) with
    | none => simp [last, found] at selected
    | some row =>
      simp [last, found] at selected
      rw [← selected]
      exact hours row (Array.mem_of_find?_eq_some found)

def aapUsesRiskExchangeCurve (risk : Risk) (rising : Bool) : Bool := risk == .present || rising

theorem rising_bst_selects_exchange_risk_curve (risk : Risk) : aapUsesRiskExchangeCurve risk true := by
  simp [aapUsesRiskExchangeCurve]

private def aapCurves (ga : Nat) (risk : Risk) (risingOnPhototherapy := false) : Option TherapyCurves := do
  let photo ← pickAap (if risk == .present then aapPhotoRisk else aapPhotoNoRisk) ga
  let exchange ← pickAap (if aapUsesRiskExchangeCurve risk risingOnPhototherapy then aapExchangeRisk else aapExchangeNoRisk) ga
  return ⟨photo, exchange⟩

private theorem aap_curve_selection_uses_gestational_caps_and_risk (ga : Nat) (risk : Risk) (rising : Bool) :
    aapCurves ga risk rising =
      (do
        let photo ← (if risk = .present then aapPhotoRisk else aapPhotoNoRisk).find? (fun entry =>
          entry.1 == min ga (if risk = .present then 38 else 40))
        let exchange ← (if risk = .present ∨ rising = true then aapExchangeRisk else aapExchangeNoRisk).find?
          (fun entry => entry.1 == min ga 38)
        some ⟨photo.2, exchange.2⟩) := by
  have p40 : ∃ row, aapPhotoNoRisk.back? = some row ∧ row.1 = 40 := ⟨_, rfl, rfl⟩
  have p38 : ∃ row, aapPhotoRisk.back? = some row ∧ row.1 = 38 := ⟨_, rfl, rfl⟩
  have e38 : ∃ row, aapExchangeNoRisk.back? = some row ∧ row.1 = 38 := ⟨_, rfl, rfl⟩
  have r38 : ∃ row, aapExchangeRisk.back? = some row ∧ row.1 = 38 := ⟨_, rfl, rfl⟩
  obtain ⟨_, hp40, cp40⟩ := p40
  obtain ⟨_, hp38, cp38⟩ := p38
  obtain ⟨_, he38, ce38⟩ := e38
  obtain ⟨_, hr38, cr38⟩ := r38
  cases risk <;> cases rising <;>
    simp [aapCurves, pickAap, aapUsesRiskExchangeCurve, hp40, cp40, hp38, cp38, he38, ce38, hr38, cr38]
    <;> simp [Option.bind_assoc]

set_option maxRecDepth 4096 in
private theorem aap_selected_curves_are_ordered (ga : Nat) (risk : Risk) (rising : Bool)
    (curves : TherapyCurves) (selected : aapCurves ga risk rising = some curves) :
    curves.phototherapy.hasOrderedHours ∧ curves.exchange.hasOrderedHours := by
  have photoNo : ∀ row ∈ aapPhotoNoRisk, row.2.hasOrderedHours := by
    intro row mem
    simp [aapPhotoNoRisk, Array.mem_def] at mem
    rcases mem with h | h | h | h | h | h <;> subst row <;> apply hourly_curves_are_ordered
  have photoRisk : ∀ row ∈ aapPhotoRisk, row.2.hasOrderedHours := by
    intro row mem
    simp [aapPhotoRisk, Array.mem_def] at mem
    rcases mem with h | h | h | h <;> subst row <;> apply hourly_curves_are_ordered
  have exchangeNo : ∀ row ∈ aapExchangeNoRisk, row.2.hasOrderedHours := by
    intro row mem
    simp [aapExchangeNoRisk, Array.mem_def] at mem
    rcases mem with h | h | h | h <;> subst row <;> apply hourly_curves_are_ordered
  have exchangeRisk : ∀ row ∈ aapExchangeRisk, row.2.hasOrderedHours := by
    intro row mem
    simp [aapExchangeRisk, Array.mem_def] at mem
    rcases mem with h | h | h | h <;> subst row <;> apply hourly_curves_are_ordered
  let photoTable := if risk == .present then aapPhotoRisk else aapPhotoNoRisk
  let exchangeTable := if aapUsesRiskExchangeCurve risk rising then aapExchangeRisk else aapExchangeNoRisk
  have orderedPhoto : ∀ row ∈ photoTable, row.2.hasOrderedHours := by
    intro row mem
    unfold photoTable at mem
    split at mem
    · exact photoRisk row mem
    · exact photoNo row mem
  have orderedExchange : ∀ row ∈ exchangeTable, row.2.hasOrderedHours := by
    intro row mem
    unfold exchangeTable at mem
    split at mem
    · exact exchangeRisk row mem
    · exact exchangeNo row mem
  change ((pickAap photoTable ga).bind fun photo =>
    (pickAap exchangeTable ga).bind fun exchange => some ⟨photo, exchange⟩) = some curves at selected
  obtain ⟨photo, p, exchange, e, eq⟩ := by
    simpa only [Option.bind_eq_some_iff, Option.some.injEq] using selected
  subst curves
  exact ⟨hourly_table_curves_are_ordered _ orderedPhoto _ _ p,
    hourly_table_curves_are_ordered _ orderedExchange _ _ e⟩

private theorem aap_selected_chart_knots_match_evaluation (ga : Nat) (risk : Risk) (rising : Bool)
    (curves : TherapyCurves) (selected : aapCurves ga risk rising = some curves) :
    (∀ i : Fin curves.phototherapy.size,
      thresholdAt curves.phototherapy (.ofNat curves.phototherapy[i].hour) = some curves.phototherapy[i].tenths) ∧
    (∀ i : Fin curves.exchange.size,
      thresholdAt curves.exchange (.ofNat curves.exchange[i].hour) = some curves.exchange[i].tenths) := by
  have ordered := aap_selected_curves_are_ordered ga risk rising curves selected
  exact ⟨ordered_chart_knot_matches_evaluation _ ordered.1, ordered_chart_knot_matches_evaluation _ ordered.2⟩

inductive SbpBucket where
  | less28
  | weeks28to29
  | weeks30to31
  | weeks32to33
  | week34
  | weeks35to37
  | atLeast38
  deriving DecidableEq

private def SbpBucket.toString : SbpBucket → String
  | .less28 => "less_28"
  | .weeks28to29 => "28_29"
  | .weeks30to31 => "30_31"
  | .weeks32to33 => "32_33"
  | .week34 => "34"
  | .weeks35to37 => "35_37"
  | .atLeast38 => "38_plus"

def sbpBucket (ga : Nat) : SbpBucket :=
  if ga < 28 then .less28
  else if ga ≤ 29 then .weeks28to29
  else if ga ≤ 31 then .weeks30to31
  else if ga ≤ 33 then .weeks32to33
  else if ga == 34 then .week34
  else if ga < 38 then .weeks35to37
  else .atLeast38

def correctedWeeks (birthWeeks birthDays postnatalDays : Nat) : Nat :=
  birthWeeks + (birthDays + postnatalDays) / 7

theorem corrected_weeks_at_birth (weeks days : Nat) (daysValid : days < 7) :
    correctedWeeks weeks days 0 = weeks := by simp [correctedWeeks, Nat.div_eq_of_lt daysValid]

theorem corrected_weeks_at_seven_days (weeks days : Nat) (daysValid : days < 7) :
    correctedWeeks weeks days 7 = weeks + 1 := by unfold correctedWeeks; omega

def pretermBucketAt (weeks : Nat) (days : Option Nat) (postnatalDays : Nat) : Option SbpBucket :=
  let first := correctedWeeks weeks (days.getD 0) postnatalDays
  let last := correctedWeeks weeks (days.getD 6) postnatalDays
  if last < 35 ∧ sbpBucket first = sbpBucket last then some (sbpBucket first) else none

private theorem correctedWeeks_mono_day (weeks earlier later postnatal : Nat) (ordered : earlier ≤ later) :
    correctedWeeks weeks earlier postnatal ≤ correctedWeeks weeks later postnatal := by
  unfold correctedWeeks
  exact Nat.add_le_add_left (Nat.div_le_div_right (Nat.add_le_add_right ordered _)) _

private theorem sbp_bucket_unchanged_between (earlier current later : Nat)
    (left : earlier ≤ current) (right : current ≤ later) (same : sbpBucket earlier = sbpBucket later) :
    sbpBucket current = sbpBucket earlier := by
  have partitions (weeks : Nat) :
      (sbpBucket weeks = .less28 ↔ weeks < 28) ∧
      (sbpBucket weeks = .weeks28to29 ↔ 28 ≤ weeks ∧ weeks < 30) ∧
      (sbpBucket weeks = .weeks30to31 ↔ 30 ≤ weeks ∧ weeks < 32) ∧
      (sbpBucket weeks = .weeks32to33 ↔ 32 ≤ weeks ∧ weeks < 34) ∧
      (sbpBucket weeks = .week34 ↔ weeks = 34) ∧
      (sbpBucket weeks = .weeks35to37 ↔ 35 ≤ weeks ∧ weeks < 38) ∧
      (sbpBucket weeks = .atLeast38 ↔ 38 ≤ weeks) := by
    by_cases a : weeks < 28 <;> by_cases b : weeks ≤ 29 <;> by_cases c : weeks ≤ 31 <;>
    by_cases d : weeks ≤ 33 <;> by_cases e : weeks = 34 <;> by_cases f : weeks < 38 <;>
      simp [sbpBucket, a, b, c, d, e, f] <;> omega
  cases h : sbpBucket earlier with
  | less28 =>
    have first := ((partitions earlier).1).mp h
    have last := ((partitions later).1).mp (same.symm.trans h)
    exact ((partitions current).1).mpr (by omega)
  | weeks28to29 =>
    have first := ((partitions earlier).2.1).mp h
    have last := ((partitions later).2.1).mp (same.symm.trans h)
    exact ((partitions current).2.1).mpr (by omega)
  | weeks30to31 =>
    have first := ((partitions earlier).2.2.1).mp h
    have last := ((partitions later).2.2.1).mp (same.symm.trans h)
    exact ((partitions current).2.2.1).mpr (by omega)
  | weeks32to33 =>
    have first := ((partitions earlier).2.2.2.1).mp h
    have last := ((partitions later).2.2.2.1).mp (same.symm.trans h)
    exact ((partitions current).2.2.2.1).mpr (by omega)
  | week34 =>
    have first := ((partitions earlier).2.2.2.2.1).mp h
    have last := ((partitions later).2.2.2.2.1).mp (same.symm.trans h)
    exact ((partitions current).2.2.2.2.1).mpr (by omega)
  | weeks35to37 =>
    have first := ((partitions earlier).2.2.2.2.2.1).mp h
    have last := ((partitions later).2.2.2.2.2.1).mp (same.symm.trans h)
    exact ((partitions current).2.2.2.2.2.1).mpr (by omega)
  | atLeast38 =>
    have first := ((partitions earlier).2.2.2.2.2.2).mp h
    have last := ((partitions later).2.2.2.2.2.2).mp (same.symm.trans h)
    exact ((partitions current).2.2.2.2.2.2).mpr (by omega)

theorem preterm_bucket_iff_all_possible_birth_days_agree (weeks postnatalDays : Nat) (bucket : SbpBucket) :
    pretermBucketAt weeks none postnatalDays = some bucket ↔
      ∀ day ≤ 6, pretermBucketAt weeks (some day) postnatalDays = some bucket := by
  let first := correctedWeeks weeks 0 postnatalDays
  let last := correctedWeeks weeks 6 postnatalDays
  constructor
  · intro accepted day valid
    change (if last < 35 ∧ sbpBucket first = sbpBucket last then some (sbpBucket first) else none) =
      some bucket at accepted
    split at accepted
    · rename_i scope
      let current := correctedWeeks weeks day postnatalDays
      have left : first ≤ current := correctedWeeks_mono_day _ _ _ _ (Nat.zero_le _)
      have right : current ≤ last := correctedWeeks_mono_day _ _ _ _ valid
      have inside : current < 35 := Nat.lt_of_le_of_lt right scope.1
      have matched := sbp_bucket_unchanged_between _ _ _ left right scope.2
      simpa [pretermBucketAt, ← show current = correctedWeeks weeks day postnatalDays from rfl,
        inside, matched] using accepted
    · contradiction
  · intro all
    have a := all 0 (by decide)
    have b := all 6 (by decide)
    change (if first < 35 ∧ sbpBucket first = sbpBucket first then some (sbpBucket first) else none) = some bucket at a
    change (if last < 35 ∧ sbpBucket last = sbpBucket last then some (sbpBucket last) else none) = some bucket at b
    by_cases low : first < 35 <;> by_cases high : last < 35 <;>
      simp [low, high] at a b
    have same := a.trans b.symm
    change (if last < 35 ∧ sbpBucket first = sbpBucket last then some (sbpBucket first) else none) = some bucket
    simp [high, same, b]

private def constantCurve (tenths : Nat) : Curve := #[⟨0, tenths⟩, ⟨sbpMaximumHours, tenths⟩]

private def pretermCurves (photoLow photoHigh exchangeLow exchangeHigh : Nat) (risk : Risk) : TherapyCurves :=
  if risk == .present then ⟨constantCurve photoLow, constantCurve exchangeLow⟩
  else ⟨constantCurve photoHigh, constantCurve exchangeHigh⟩

def termCurve (at24 at36 at48 at72 at96 at120 : Nat) : Curve :=
  #[⟨24, at24⟩, ⟨36, at36⟩, ⟨48, at48⟩, ⟨72, at72⟩, ⟨96, at96⟩, ⟨120, at120⟩, ⟨168, at120⟩]

private def sbpBaseCurves : SbpBucket → Risk → TherapyCurves
  | .less28, risk => pretermCurves 50 60 110 140 risk
  | .weeks28to29, risk => pretermCurves 60 80 120 140 risk
  | .weeks30to31, risk => pretermCurves 80 100 130 160 risk
  | .weeks32to33, risk => pretermCurves 100 120 150 180 risk
  | .week34, risk => pretermCurves 100 120 170 190 risk
  | .weeks35to37, _ => ⟨termCurve 80 95 110 130 140 150, termCurve 150 160 170 180 200 210⟩
  | .atLeast38, _ => ⟨termCurve 100 115 130 150 160 170, termCurve 180 200 210 220 230 240⟩

def sbpTermReductionTenths (bucket : SbpBucket) (risk : Risk) : Nat :=
  if risk == .present && (bucket == .weeks35to37 || bucket == .atLeast38) then 20 else 0

def sbpChartCurves (bucket : SbpBucket) (risk : Risk) : TherapyCurves :=
  let curves := sbpBaseCurves bucket risk
  let reduction := sbpTermReductionTenths bucket risk
  {curves with phototherapy := curves.phototherapy.map fun p => {p with tenths := p.tenths - reduction}}

theorem sbp_five_to_seven_day_rows (a b c d e last : Nat) :
    (termCurve a b c d e last)[5]? = some ⟨120, last⟩ ∧
    (termCurve a b c d e last)[6]? = some ⟨168, last⟩ := by
  simp [termCurve]

theorem sbp_term_exchange_curve_is_unchanged_by_risk :
    (sbpChartCurves .weeks35to37 .present).exchange = (sbpChartCurves .weeks35to37 .noRisk).exchange ∧
      (sbpChartCurves .atLeast38 .present).exchange = (sbpChartCurves .atLeast38 .noRisk).exchange := by
  simp [sbpChartCurves, sbpBaseCurves]

private structure PercentilePoint where
  hour : Nat
  p40 : Nat
  p75 : Nat
  p95 : Nat

-- Visual readings of Figure 2, rounded to 0.5 mg/dL. Analysis uses a ±1 mg/dL reading band.
-- The bands describe the graphical reading, not clinical prediction intervals.
private def bhutaniPoints : Array PercentilePoint := #[
  ⟨18, 45, 55, 70⟩, ⟨20, 45, 55, 75⟩, ⟨24, 50, 65, 80⟩, ⟨28, 55, 70, 90⟩,
  ⟨40, 75, 100, 120⟩, ⟨44, 80, 100, 125⟩, ⟨48, 85, 110, 130⟩,
  ⟨60, 95, 125, 150⟩, ⟨72, 110, 135, 160⟩
]

private def percentileCurve (getPercentile : PercentilePoint → Nat) : Curve :=
  bhutaniPoints.map fun p => ⟨p.hour, getPercentile p⟩

private theorem round_ratio_of_multiple (value duration : Nat) (positive : 0 < duration) :
    roundThresholdRatio (value * duration) duration = value := by
  have numerator : 2 * (value * duration) + duration = (2 * value + 1) * duration := by
    rw [Nat.add_mul, Nat.mul_assoc, Nat.one_mul]
  unfold roundThresholdRatio
  rw [numerator, Nat.mul_div_mul_right _ _ positive]
  omega

private theorem interpolate_as_weighted_sum (age : ExactRat) (lower upper : ThresholdPoint)
    (ordered : lower.hour < upper.hour) :
    let duration := age.den * (upper.hour - lower.hour)
    let elapsed := age.num - Int.ofNat (lower.hour * age.den)
    linearInterpolateScaled age lower upper =
      roundThresholdRatio ((duration - elapsed) * (lower.tenths : Int) + elapsed * upper.tenths).toNat duration := by
  have durationPositive : 0 < age.den * (upper.hour - lower.hour) :=
    Nat.mul_pos age.denPos (by omega)
  by_cases constant : lower.tenths = upper.tenths
  · rw [equal_adjacent_values_remain_constant _ _ _ constant]
    dsimp only
    have weighted :
        ((↑(age.den * (upper.hour - lower.hour)) - (age.num - ↑(lower.hour * age.den))) * (lower.tenths : Int) +
          (age.num - ↑(lower.hour * age.den)) * upper.tenths).toNat =
        lower.tenths * (age.den * (upper.hour - lower.hour)) := by
      rw [← constant]
      rw [← Int.add_mul, Int.sub_add_cancel, ← Int.natCast_mul, Int.toNat_natCast, Nat.mul_comm]
    simp only [Int.ofNat_eq_natCast]
    rw [weighted, round_ratio_of_multiple _ _ durationPositive]
  · simp [linearInterpolateScaled, constant, Nat.not_le.mpr ordered]
    congr 2
    grind

private theorem segment_preserves_order (age : ExactRat) (lo hi aLo aHi bLo bHi : Nat)
    (hours : lo < hi)
    (insideLower : age.ge (.ofNat lo) = true)
    (insideUpper : age.le (.ofNat hi) = true)
    (lowerOrder : aLo ≤ bLo) (upperOrder : aHi ≤ bHi) :
    segmentThreshold age ⟨lo, aLo⟩ ⟨hi, aHi⟩ ≤
      segmentThreshold age ⟨lo, bLo⟩ ⟨hi, bHi⟩ := by
  unfold segmentThreshold
  by_cases first : atHour age lo = true
  · simpa only [first, ite_true] using lowerOrder
  by_cases last : atHour age hi = true
  · simpa [first, last] using upperOrder
  simp only [first, last]
  rw [interpolate_as_weighted_sum _ _ _ hours, interpolate_as_weighted_sum _ _ _ hours]
  dsimp only
  let elapsed := age.num - Int.ofNat (lo * age.den)
  let duration := age.den * (hi - lo)
  have elapsedPos : 0 ≤ elapsed := by
    simp [ExactRat.ge, ExactRat.le, ExactRat.ofNat] at insideLower
    simp [elapsed, Int.natCast_mul]
    omega
  have remainingPos : 0 ≤ (duration : Int) - elapsed := by
    simp [ExactRat.le, ExactRat.ofNat] at insideUpper
    simp only [duration, elapsed, Int.natCast_mul, Int.ofNat_eq_natCast,
      Int.ofNat_sub (Nat.le_of_lt hours)]
    rw [Int.mul_sub]
    grind
  have lowerWeighted := Int.mul_le_mul_of_nonneg_left (Int.ofNat_le.mpr lowerOrder) remainingPos
  have upperWeighted := Int.mul_le_mul_of_nonneg_left (Int.ofNat_le.mpr upperOrder) elapsedPos
  have counted := Int.toNat_le_toNat (Int.add_le_add lowerWeighted upperWeighted)
  unfold roundThresholdRatio
  apply Nat.div_le_div_right
  exact Nat.add_le_add_right (Nat.mul_le_mul_left 2 counted) duration

private theorem percentile_adjacent_preserves_order (age : ExactRat) (first : PercentilePoint)
    (rest : List PercentilePoint) (a b : PercentilePoint → Nat)
    (sorted : (first :: rest).Pairwise (fun p q => p.hour < q.hour))
    (started : age.ge (.ofNat first.hour) = true)
    (values : ∀ p ∈ first :: rest, a p ≤ b p) :
    adjacentThreshold age ⟨first.hour, a first⟩ (rest.map fun p => ⟨p.hour, a p⟩) ≤
      adjacentThreshold age ⟨first.hour, b first⟩ (rest.map fun p => ⟨p.hour, b p⟩) := by
  induction rest generalizing first with
  | nil => exact values first (by simp)
  | cons next remaining ih =>
    by_cases near : age.le (.ofNat next.hour) = true
    · simp only [List.map_cons, adjacentThreshold, near, ite_true]
      exact segment_preserves_order age first.hour next.hour (a first) (a next) (b first) (b next)
        ((List.pairwise_cons.mp sorted).1 _ (by simp)) started near
        (values first (by simp)) (values next (by simp))
    · have after : age.ge (.ofNat next.hour) = true := by
        simp [ExactRat.ge, ExactRat.le, ExactRat.ofNat] at near ⊢
        omega
      simpa [adjacentThreshold, near] using
        ih next (List.pairwise_cons.mp sorted).2 after (fun p mem => values p (List.mem_cons_of_mem _ mem))

private theorem adjacent_after_last (age : ExactRat) (p : ThresholdPoint) (tail : List ThresholdPoint)
    (ordered : (p :: tail).Pairwise (fun a b => a.hour < b.hour))
    (after : age.ge (.ofNat ((p :: tail).getLast (by simp)).hour) = true) :
    adjacentThreshold age p tail = ((p :: tail).getLast (by simp)).tenths := by
  induction tail generalizing p with
  | nil => rfl
  | cons next remaining ih =>
    rw [List.getLast_cons_cons] at after ⊢
    by_cases near : age.le (.ofNat next.hour) = true
    · have timeOrder := (List.pairwise_cons.mp ordered).1 next (by simp)
      cases remaining with
      | nil =>
        have atNext : atHour age next.hour = true := by
          simp [atHour, ExactRat.ge, ExactRat.le, ExactRat.ofNat, Int.ofNat_eq_natCast] at near after ⊢
          omega
        have notAtFirst : atHour age p.hour = false := by
          simp [atHour, Int.ofNat_eq_natCast] at atNext ⊢
          have positive := age.denPos
          exact fun h => (Nat.ne_of_lt timeOrder)
            (Nat.eq_of_mul_eq_mul_right positive (by omega))
        simp [adjacentThreshold, near, segmentThreshold, notAtFirst, atNext]
      | cons later rest =>
        have earlier := ((List.pairwise_cons.mp (List.pairwise_cons.mp ordered).2).1 _
          (List.getLast_mem (by simp : later :: rest ≠ [])))
        rw [List.getLast_cons_cons] at after
        simp [ExactRat.ge, ExactRat.le, ExactRat.ofNat] at after near
        have strict := Nat.mul_lt_mul_of_pos_right earlier age.denPos
        omega
    · simpa [adjacentThreshold, near] using ih next (List.pairwise_cons.mp ordered).2 after

private theorem threshold_uses_adjacent (curve : Curve) (age : ExactRat) (first : ThresholdPoint)
    (points : curve.toList = first :: curve.toList.drop 1)
    (ordered : curve.toList.Pairwise (fun a b => a.hour < b.hour))
    (started : age.ge (.ofNat first.hour) = true) :
    thresholdAt curve age = some (adjacentThreshold age first (curve.toList.drop 1)) := by
  have atFirst : curve[0]? = some first := by
    rw [← Array.getElem?_toList, points]
    rfl
  have last : curve.back? = some ((first :: curve.toList.drop 1).getLast (by simp)) := by
    rw [← Array.getLast?_toList]
    exact (congrArg List.getLast? points).trans (List.getLast?_eq_some_getLast (by simp))
  have notBefore : age.lt (.ofNat first.hour) = false := by
    simp [ExactRat.lt, ExactRat.ge, ExactRat.le] at started ⊢
    omega
  have orderedTail : (first :: curve.toList.drop 1).Pairwise (fun a b => a.hour < b.hour) :=
    points ▸ ordered
  simp only [thresholdAt, atFirst, notBefore, Bool.false_eq_true, ite_false, last]
  split
  · rename_i atStart
    cases tail : curve.toList.drop 1 with
    | nil => rfl
    | cons next rest =>
      rw [tail] at orderedTail
      have earlier := (List.pairwise_cons.mp orderedTail).1 next (by simp)
      have near : age.le (.ofNat next.hour) = true := by
        simp [atHour, ExactRat.le, ExactRat.ofNat, Int.ofNat_eq_natCast] at atStart ⊢
        rw [atStart]
        exact_mod_cast Nat.mul_le_mul_right age.den (Nat.le_of_lt earlier)
      simp [adjacentThreshold, near, segmentThreshold, atStart]
  · split
    · rename_i after
      exact congrArg some (adjacent_after_last age first _ orderedTail after).symm
    · rfl

private theorem ordered_curve_list (curve : Curve) (ordered : curve.hasOrderedHours) :
    curve.toList.Pairwise (fun a b => a.hour < b.hour) := by
  apply List.pairwise_iff_getElem.mpr
  intro i j hi hj less
  exact ordered ⟨i, by simpa using hi⟩ ⟨j, by simpa using hj⟩ less

private theorem adjacent_value_bound (age : ExactRat) (p : ThresholdPoint) (tail : List ThresholdPoint)
    (bound : Nat) (isLower : Bool)
    (ordered : (p :: tail).Pairwise (fun a b => a.hour < b.hour))
    (started : age.ge (.ofNat p.hour) = true)
    (bounds : ∀ q ∈ p :: tail, if isLower then bound ≤ q.tenths else q.tenths ≤ bound) :
    if isLower then bound ≤ adjacentThreshold age p tail
    else adjacentThreshold age p tail ≤ bound := by
  induction tail generalizing p with
  | nil => exact bounds p (by simp)
  | cons next remaining ih =>
    by_cases near : age.le (.ofNat next.hour) = true
    · simp only [adjacentThreshold, near, ite_true]
      have hours := (List.pairwise_cons.mp ordered).1 next (by simp)
      have a := bounds p (by simp)
      have b := bounds next (by simp)
      have constant : segmentThreshold age ⟨p.hour, bound⟩ ⟨next.hour, bound⟩ = bound := by
        simp [segmentThreshold, linearInterpolateScaled]
      cases isLower
      · simpa [constant] using segment_preserves_order age p.hour next.hour p.tenths next.tenths bound bound
          hours started near a b
      · simpa [constant] using segment_preserves_order age p.hour next.hour bound bound p.tenths next.tenths
          hours started near a b
    · have after : age.ge (.ofNat next.hour) = true := by
        simp [ExactRat.ge, ExactRat.le, ExactRat.ofNat] at near ⊢
        omega
      simpa [adjacentThreshold, near] using
        ih next (List.pairwise_cons.mp ordered).2 after (fun q mem => bounds q (List.mem_cons_of_mem _ mem))

private def orderedTherapyPoints (photo exchange : ThresholdPoint) : List ThresholdPoint → List ThresholdPoint → Bool
  | [], rest => photo.tenths ≤ exchange.tenths && rest.all (fun p => photo.tenths ≤ p.tenths)
  | rest, [] => photo.tenths ≤ exchange.tenths && rest.all (fun p => p.tenths ≤ exchange.tenths)
  | p :: ps, e :: es => photo.hour == exchange.hour && photo.tenths ≤ exchange.tenths &&
      p.hour == e.hour && orderedTherapyPoints p e ps es

private theorem ordered_therapy_adjacent (age : ExactRat) (photo exchange : ThresholdPoint)
    (ps es : List ThresholdPoint)
    (pOrder : (photo :: ps).Pairwise (fun a b => a.hour < b.hour))
    (eOrder : (exchange :: es).Pairwise (fun a b => a.hour < b.hour))
    (pStart : age.ge (.ofNat photo.hour) = true)
    (eStart : age.ge (.ofNat exchange.hour) = true)
    (checked : orderedTherapyPoints photo exchange ps es) :
    adjacentThreshold age photo ps ≤ adjacentThreshold age exchange es := by
  induction ps generalizing photo exchange es with
  | nil =>
    simp only [orderedTherapyPoints, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at checked
    exact adjacent_value_bound age exchange es photo.tenths true eOrder eStart (fun p mem => by
      rcases List.mem_cons.mp mem with rfl | tail
      · exact checked.1
      · exact checked.2 _ tail)
  | cons p ps ih =>
    cases es with
    | nil =>
      simp only [orderedTherapyPoints, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at checked
      exact adjacent_value_bound age photo (p :: ps) exchange.tenths false pOrder pStart (fun q mem => by
        rcases List.mem_cons.mp mem with rfl | tail
        · exact checked.1
        · exact checked.2 _ tail)
    | cons e es =>
      simp only [orderedTherapyPoints, Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at checked
      obtain ⟨⟨⟨same, values⟩, next⟩, rest⟩ := checked
      by_cases near : age.le (.ofNat p.hour) = true
      · have nextValues : p.tenths ≤ e.tenths := by
          cases ps <;> cases es <;> simp_all [orderedTherapyPoints]
        have hours := (List.pairwise_cons.mp pOrder).1 p (by simp)
        simp only [adjacentThreshold, near, ← next, ite_true]
        exact (by
          cases photo; cases exchange; cases p; cases e
          dsimp at same next ⊢
          subst_vars
          exact segment_preserves_order age _ _ _ _ _ _ hours pStart near values nextValues)
      · have after : age.ge (.ofNat p.hour) = true := by
          simp [ExactRat.ge, ExactRat.le, ExactRat.ofNat] at near ⊢
          omega
        simpa [adjacentThreshold, near, ← next] using ih p e es
          (List.pairwise_cons.mp pOrder).2 (List.pairwise_cons.mp eOrder).2
          after (next ▸ after) rest

private theorem bhutani_threshold_order (age : ExactRat) (a b : PercentilePoint → Nat)
    (values : ∀ p ∈ bhutaniPoints, a p ≤ b p)
    (left right : Nat) (ha : thresholdAt (percentileCurve a) age = some left)
    (hb : thresholdAt (percentileCurve b) age = some right) : left ≤ right := by
  have first : bhutaniPoints[0]? = some ⟨18, 45, 55, 70⟩ := rfl
  have finish : bhutaniPoints.back? = some ⟨72, 110, 135, 160⟩ := rfl
  have startMember : (⟨18, 45, 55, 70⟩ : PercentilePoint) ∈ bhutaniPoints := Array.mem_iff_getElem?.mpr ⟨0, first⟩
  have endMember : (⟨72, 110, 135, 160⟩ : PercentilePoint) ∈ bhutaniPoints :=
    Array.mem_iff_getElem?.mpr ⟨_, Array.back?_eq_getElem? ▸ finish⟩
  simp only [thresholdAt, percentileCurve, Array.getElem?_map, first, Option.map_some,
    Array.back?_map, finish, Array.toList_map, ← List.map_drop] at ha hb
  by_cases before : age.lt (.ofNat 18) = true
  · simp [before] at ha
  by_cases atStart : atHour age 18 = true
  · simp [before, atStart] at ha hb
    simpa [← ha, ← hb] using values _ startMember
  by_cases last : age.ge (.ofNat 72) = true
  · simp [before, atStart, last] at ha hb
    simpa [← ha, ← hb] using values _ endMember
  simp [before, atStart, last] at ha hb
  have started : age.ge (.ofNat 18) = true := by
    simp [ExactRat.lt, ExactRat.le, ExactRat.ge, ExactRat.ofNat] at before ⊢
    omega
  rw [← ha, ← hb]
  exact percentile_adjacent_preserves_order age ⟨18, 45, 55, 70⟩ (bhutaniPoints.toList.drop 1) a b
    (by decide) started (by intro p mem; exact values p (by simpa [Array.mem_def, bhutaniPoints] using mem))

private theorem bhutani_percentiles_are_ordered (age : ExactRat) (p40 p75 p95 : Nat)
    (h40 : thresholdAt (percentileCurve (·.p40)) age = some p40)
    (h75 : thresholdAt (percentileCurve (·.p75)) age = some p75)
    (h95 : thresholdAt (percentileCurve (·.p95)) age = some p95) : p40 ≤ p75 ∧ p75 ≤ p95 := by
  constructor
  · apply bhutani_threshold_order age (·.p40) (·.p75) (left := p40) (right := p75) _ h40 h75
    intro p mem
    simp [bhutaniPoints, Array.mem_def] at mem
    rcases mem with h | h | h | h | h | h | h | h | h <;> subst p <;> decide
  · apply bhutani_threshold_order age (·.p75) (·.p95) (left := p75) (right := p95) _ h75 h95
    intro p mem
    simp [bhutaniPoints, Array.mem_def] at mem
    rcases mem with h | h | h | h | h | h | h | h | h <;> subst p <;> decide

private def bhutaniApplicability : String :=
  "Coorte de Bhutani: recém-nascidos clinicamente bem com ≥36 semanas e peso ao nascer ≥2.000 g ou com ≥35 semanas e peso ≥2.500 g. Use a primeira BST pré-alta entre 18 e 72 horas, em RN adequado para a idade gestacional, Coombs direto sem positividade conhecida e sem fototerapia prévia."

private def tenthsJson (value : Nat) : Value := .num (JsonNum.ofScaled (Int.ofNat value) 1)

private def PercentilePoint.toJson (p : PercentilePoint) : Value :=
  .obj #[("hour", Value.ofNat p.hour), ("percentile40", tenthsJson p.p40),
    ("percentile75", tenthsJson p.p75), ("percentile95", tenthsJson p.p95)]

inductive Urgency where
  | safe
  | caution
  | phototherapy
  | escalation
  | exchange
  deriving DecidableEq

private def Urgency.toString : Urgency → String
  | .safe => "safe"
  | .caution => "caution"
  | .phototherapy => "phototherapy"
  | .escalation => "escalation"
  | .exchange => "exchange"

private def Urgency.label (protocol : Protocol) : Urgency → String
  | .safe => "abaixo dos limiares da tabela"
  | .caution => "atenção e reavaliação"
  | .phototherapy => if protocol == .aap then "fototerapia indicada" else "limiar de fototerapia atingido"
  | .escalation => if protocol == .aap then "escalonar cuidado" else "avaliação neonatal urgente"
  | .exchange => if protocol == .aap then "limiar de exsanguineotransfusão atingido" else "avaliação neonatal urgente para exsanguineotransfusão"

def aapEscalationThreshold (exchangeTenths : Nat) : Nat := exchangeTenths - 20

theorem aap_escalation_is_twenty_tenths_below_exchange (exchangeTenths : Nat) (valid : 20 ≤ exchangeTenths) :
    aapEscalationThreshold exchangeTenths + 20 = exchangeTenths := by
  unfold aapEscalationThreshold
  omega

def exactTenths (tenths : Nat) : ExactRat := (ExactRat.ofNat tenths).divPosNat 10 (by decide)

def therapyUrgency (protocol : Protocol) (measure : MeasureType) (value : ExactRat) (photo exchange : Nat)
    (escalation : Option Nat) : Urgency :=
  if value.ge (exactTenths exchange) then .exchange
  else if escalation.any (fun threshold => value.ge (exactTenths threshold)) then .escalation
  else if value.ge (exactTenths photo) then .phototherapy
  else if measure == .btc && (protocol == .sbp || value.ge (.ofNat 15) || value.ge (exactTenths (photo - 30))) then .caution
  else .safe

theorem at_or_above_exchange_takes_priority (protocol : Protocol) (measure : MeasureType) (value : ExactRat) (photo exchange : Nat)
    (escalation : Option Nat) (atExchange : value.ge (exactTenths exchange) = true) :
    therapyUrgency protocol measure value photo exchange escalation = .exchange := by
  simp [therapyUrgency, atExchange]

theorem aap_escalation_precedes_phototherapy (measure : MeasureType) (value : ExactRat) (photo exchange escalation : Nat)
    (belowExchange : value.ge (exactTenths exchange) = false)
    (atEscalation : value.ge (exactTenths escalation) = true) :
    therapyUrgency .aap measure value photo exchange (some escalation) = .escalation := by
  simp [therapyUrgency, belowExchange, atEscalation]

inductive Zone where
  | low
  | lowIntermediate
  | highIntermediate
  | high
  | indeterminate
  deriving DecidableEq

private def Zone.toString : Zone → String
  | .low => "low"
  | .lowIntermediate => "lowInter"
  | .highIntermediate => "highInter"
  | .indeterminate => "indeterminate"
  | .high => "high"

private def Zone.label : Zone → String
  | .low => "Zona de Baixo Risco"
  | .lowIntermediate => "Zona de Risco Intermediário-Baixo"
  | .highIntermediate => "Zona de Risco Intermediário-Alto"
  | .indeterminate => "Zona indeterminada pela resolução da figura"
  | .high => "Zona de Alto Risco"

private def Zone.deltaLabel : Zone → String
  | .low => "Abaixo do P40"
  | .lowIntermediate => "Acima do P40"
  | .highIntermediate => "Acima do P75"
  | .indeterminate => "Próximo a uma linha do nomograma"
  | .high => "Acima do P95"

def nearBhutaniLine (value : ExactRat) (center : Nat) : Bool :=
  value.ge (exactTenths (center - 10)) && value.le (exactTenths (center + 10))

def bhutaniZone (value : ExactRat) (p40 p75 p95 : Nat) : Zone :=
  if nearBhutaniLine value p40 || nearBhutaniLine value p75 || nearBhutaniLine value p95 then .indeterminate
  else if value.ge (exactTenths p95) then .high
  else if value.ge (exactTenths p75) then .highIntermediate
  else if value.ge (exactTenths p40) then .lowIntermediate
  else .low

theorem near_any_percentile_is_indeterminate (value : ExactRat) (p40 p75 p95 : Nat)
    (near : nearBhutaniLine value p40 || nearBhutaniLine value p75 || nearBhutaniLine value p95) :
    bhutaniZone value p40 p75 p95 = .indeterminate := by simp [bhutaniZone, near]

theorem above_p95_outside_bands_is_high (value : ExactRat) (p40 p75 p95 : Nat)
    (clear : (nearBhutaniLine value p40 || nearBhutaniLine value p75 || nearBhutaniLine value p95) = false)
    (above : value.ge (exactTenths p95) = true) :
    bhutaniZone value p40 p75 p95 = .high := by simp [bhutaniZone, clear, above]

theorem bhutani_zones_outside_graphic_margins (value : ExactRat) (p40 p75 p95 : Nat)
    (clear : (nearBhutaniLine value p40 || nearBhutaniLine value p75 || nearBhutaniLine value p95) = false) :
    let zone := bhutaniZone value p40 p75 p95
    let above40 := value.ge (exactTenths p40)
    let above75 := value.ge (exactTenths p75)
    let above95 := value.ge (exactTenths p95)
    (zone = .low ↔ above40 = false ∧ above75 = false ∧ above95 = false) ∧
    (zone = .lowIntermediate ↔ above40 = true ∧ above75 = false ∧ above95 = false) ∧
    (zone = .highIntermediate ↔ above75 = true ∧ above95 = false) ∧
    (zone = .high ↔ above95 = true) := by
  cases h40 : value.ge (exactTenths p40) <;> cases h75 : value.ge (exactTenths p75) <;>
    cases h95 : value.ge (exactTenths p95) <;> simp [bhutaniZone, clear, h40, h75, h95]

inductive Suspension where
  | notApplicable
  | continue
  | eligible
  | review
  deriving DecidableEq

private def Suspension.toString : Suspension → String
  | .notApplicable => "not-applicable"
  | .continue => "continue"
  | .eligible => "eligible"
  | .review => "review"

private def Suspension.label : Suspension → String
  | .notApplicable => "suspensão não avaliada"
  | .continue => "limiar de suspensão não atingido"
  | .eligible => "limiar de suspensão atingido"
  | .review => "reavaliar a fototerapia em curso"

def suspensionThreshold (ga : Nat) (age : ExactRat) (photo : Nat) (underTherapy : Bool) : Option Nat :=
  if !underTherapy then none
  else if ga < termTableGa then some (photo - 20)
  else if age.lt (.ofNat 120) then some (if ga ≥ 38 then 115 else 95)
  else some 140

theorem sbp_suspension_threshold_partition (ga : Nat) (age : ExactRat) (photo : Nat) (treated : Bool) :
    suspensionThreshold ga age photo treated =
      if !treated then none else if ga < 35 then some (photo - 20)
      else if 120 * age.den ≤ age.num then some 140
      else if 38 ≤ ga then some 115 else some 95 := by
  cases treated <;> by_cases preterm : ga < 35 <;> by_cases age38 : 38 ≤ ga <;>
    by_cases after : 120 * (age.den : Int) ≤ age.num <;>
    simp [suspensionThreshold, termTableGa, preterm, age38, ExactRat.lt, ExactRat.ofNat, after, Int.not_lt.mpr, Int.lt_of_not_ge] <;> omega

def suspensionStatus (value : ExactRat) (measure : MeasureType) (threshold : Option Nat)
    (urgency : Urgency) : Suspension :=
  match threshold, measure with
  | some limit, .bst =>
    if urgency == .exchange || urgency == .escalation || !value.le (exactTenths limit) then .continue
    else if urgency == .phototherapy then .review
    else .eligible
  | _, _ => .notApplicable

theorem tcb_never_marks_suspension_eligible (value : ExactRat) (threshold : Option Nat) (urgency : Urgency) :
    suspensionStatus value .btc threshold urgency = .notApplicable := by
  cases threshold <;> simp [suspensionStatus]

theorem sbp_overlap_requires_review (value : ExactRat) (photo exchange stop : Nat)
    (atPhoto : value.ge (exactTenths photo) = true)
    (belowExchange : value.ge (exactTenths exchange) = false)
    (canStop : value.le (exactTenths stop) = true) :
    suspensionStatus value .bst (some stop) (therapyUrgency .sbp .bst value photo exchange none) = .review := by
  simp [therapyUrgency, suspensionStatus, atPhoto, belowExchange, canStop]

theorem critical_urgency_prevents_suspension (value : ExactRat) (stop : Nat) :
    suspensionStatus value .bst (some stop) .exchange = .continue ∧
    suspensionStatus value .bst (some stop) .escalation = .continue := by
  simp [suspensionStatus]

private structure Input where
  protocol : Protocol
  ga : Nat
  age : JsonNum
  total : JsonNum
  measure : MeasureType
  risk : Risk
  underTherapy : Bool
  birthDays : Option Nat
  birthWeight : Option Nat
  cohortConfirmed : Bool
  risingOnPhototherapy : Option Bool

private def parseGa (input : Value) : Option Nat := do
  let ga ← input.getInt? "ga"
  guard (Int.ofNat minimumGa ≤ ga && ga ≤ Int.ofNat maximumGa)
  return ga.toNat

private def parseInput (protocol : Protocol) (risk : Risk) (input : Value) : Option Input := do
  let ga ← parseGa input
  let age ← (NumberRange.fromNats 0 maximumAgeHours).read input "ageHours"
  let total ← (NumberRange.fromNats 0 maximumBilirubin).read input "bilirubinTotal"
  let measure ← (input.getStr? "measureType").bind MeasureType.parse
  let underTherapy ← input.getBool? "isUnderPhototherapy"
  let birthDays ← match input.getField? "birthGestationalDays" with
    | some _ => do
      let days ← input.getInt? "birthGestationalDays"
      guard (0 ≤ days && days ≤ 6)
      pure (some days.toNat)
    | none => pure none
  let weight := (input.getInt? "birthWeightGrams").bind fun w => if w > 0 then some w.toNat else none
  let rising ← match input.getField? "risingOnPhototherapy" with
    | some _ => some <$> input.getBool? "risingOnPhototherapy"
    | none => pure none
  return ⟨protocol, ga, age, total, measure, risk, underTherapy, birthDays, weight,
    input.getBool? "cohortConfirmed" == some true, rising⟩

private def Input.sampleHours (input : Input) : ExactRat := ExactRat.ofJsonNum input.age

private def Input.completedDays (input : Input) : Nat :=
  input.sampleHours.num.toNat / (24 * input.sampleHours.den)

def bhutaniPopulation (weeks weight : Nat) : Bool :=
  (weeks ≥ 36 && weight ≥ 2000) || (weeks ≥ 35 && weight ≥ 2500)

theorem bhutani_35_week_weight (weight : Nat) : bhutaniPopulation 35 weight = decide (2500 ≤ weight) := by
  simp [bhutaniPopulation]

private def Input.scopeErrors (input : Input) : Array (String × String) :=
  let checks : Array (Bool × String × String) := match input.protocol with
    | .aap => #[
      (input.underTherapy && input.risk == .noRisk && input.risingOnPhototherapy.isNone,
        "risingOnPhototherapy", "Informe se a BST aumenta apesar da fototerapia para selecionar a curva de escalonamento e exsanguineotransfusão."),
      (!input.underTherapy && input.risingOnPhototherapy == some true,
        "risingOnPhototherapy", "BST em elevação apesar de fototerapia exige fototerapia em curso."),
      (input.ga < termTableGa, "ga", "A tabela AAP 2022 deste módulo é aplicável apenas a RN com IG ≥35 semanas."),
      (input.sampleHours.lt (.ofNat aapMinimumHours), "ageHours", "As tabelas AAP 2022 deste módulo começam com 1 hora de vida.")]
    | .bhutani => #[
      (!(input.birthWeight.any (bhutaniPopulation input.ga)), "birthWeightGrams",
        "A coorte incluía ≥36 semanas e peso ≥2.000 g ou ≥35 semanas e peso ≥2.500 g. Informe o peso ao nascer em gramas."),
      (!input.cohortConfirmed || input.underTherapy, "cohortConfirmed",
        "Confirme que esta é a primeira BST pré-alta entre 18 e 72 horas, antes da fototerapia, em RN clinicamente bem, adequado para a idade gestacional e sem Coombs direto positivo conhecido."),
      (input.ga < termTableGa, "ga", "O nomograma de Bhutani é aplicável apenas a RN com IG ≥35 semanas."),
      (input.sampleHours.lt (.ofNat bhutaniMinimumHours) || input.sampleHours.gt (.ofNat bhutaniMaximumHours),
        "ageHours", "O nomograma de Bhutani deve ser usado entre 18 e 72 horas de vida."),
      (input.measure != .bst, "measureType", "O nomograma de Bhutani foi validado para bilirrubina sérica total (BST), não BTc.")]
    | .sbp =>
      let late := input.sampleHours.gt (.ofNat sbpMaximumHours)
      #[(input.ga < termTableGa && (pretermBucketAt input.ga input.birthDays input.completedDays).isNone,
        "birthGestationalDays", if input.birthDays.isNone then
          "Informe os dias adicionais de gestação ao nascer para identificar a faixa corrigida da Tabela 10."
          else "A idade corrigida já atingiu 35 semanas. A Tabela 10 termina em 34 semanas e 6 dias; a Tabela 9 se refere à idade ao nascer."),
        (late, "ageHours", "As tabelas SBP deste módulo cobrem até 168 horas (7 dias) de vida."),
        (!late && input.ga ≥ termTableGa && input.sampleHours.lt (.ofNat sbpTermMinimumHours),
          "ageHours", "Os limiares SBP para RN com IG ≥35 semanas estão disponíveis a partir de 24 horas de vida.")]
  (checks.filter Prod.fst).map Prod.snd

private def Input.protocolDomain (input : Input) : Prop :=
  match input.protocol with
  | .aap =>
    35 ≤ input.ga ∧ input.sampleHours.lt (.ofNat 1) = false ∧
    (input.underTherapy = true → input.risk = .noRisk → input.risingOnPhototherapy.isSome = true) ∧
    (input.risingOnPhototherapy = some true → input.underTherapy = true)
  | .sbp =>
    input.sampleHours.gt (.ofNat 168) = false ∧
    if input.ga < 35 then (pretermBucketAt input.ga input.birthDays input.completedDays).isSome = true
    else input.sampleHours.lt (.ofNat 24) = false
  | .bhutani =>
    35 ≤ input.ga ∧ input.sampleHours.lt (.ofNat 18) = false ∧ input.sampleHours.gt (.ofNat 72) = false ∧
    input.birthWeight.any (bhutaniPopulation input.ga) = true ∧
    input.cohortConfirmed = true ∧ input.underTherapy = false ∧ input.measure = .bst

private theorem scope_errors_iff_protocol_domain (input : Input) :
    input.scopeErrors = #[] ↔ input.protocolDomain := by
  cases protocol : input.protocol with
  | aap =>
    have gaRule : decide (input.ga < termTableGa) = false ↔ 35 ≤ input.ga :=
      Iff.trans (decide_eq_false_iff_not) Nat.not_lt
    cases therapy : input.underTherapy <;> cases risk : input.risk <;>
      cases rising : input.risingOnPhototherapy with
    | none =>
      simp [Input.scopeErrors, Input.protocolDomain, protocol, therapy, risk, rising, aapMinimumHours, gaRule]
    | some flag =>
      cases flag <;> simp [Input.scopeErrors, Input.protocolDomain, protocol, therapy, risk, rising,
        aapMinimumHours, gaRule]
  | sbp =>
    by_cases ga : input.ga < 35 <;>
      cases bucket : pretermBucketAt input.ga input.birthDays input.completedDays <;>
      cases late : input.sampleHours.gt (.ofNat 168) <;>
      cases early : input.sampleHours.lt (.ofNat 24) <;>
      simp [Input.scopeErrors, Input.protocolDomain, protocol, termTableGa,
        sbpMaximumHours, sbpTermMinimumHours, ga, bucket, late, early] <;> omega
  | bhutani =>
    cases measure : input.measure <;>
      simp [Input.scopeErrors, Input.protocolDomain, protocol, termTableGa, bhutaniMinimumHours,
        bhutaniMaximumHours, measure] <;> grind

private def ageString (age : JsonNum) : String := MedCalc.FloatDecimal.formatInputNumber age

private def formatDelta (value : Float) : String :=
  if value == 0 then "no limiar"
  else
    let amount := MedCalc.FloatDecimal.formatFixedValue value.abs 1
    if value > 0 then s!"{amount} mg/dL acima" else s!"{amount} mg/dL abaixo"

private def Input.latestMeasurementJson (input : Input) : Value :=
  .obj #[("id", .str "latest"), ("ageHours", .num input.age),
    ("value", .num input.total), ("unit", .str "mg/dL"), ("type", .str input.measure.toString)]

private structure TherapyResult where
  photo : Nat
  exchange : Nat
  escalation : Option Nat := none
  bucket : Option SbpBucket := none
  riskNote : Option String := none
  suspensionThreshold : Option Nat := none

private def clinicalRiskNote (bucket : SbpBucket) (risk : Risk) : String :=
  if risk == .noRisk then "Sem ajuste adicional por fatores agravantes."
  else if sbpTermReductionTenths bucket risk > 0 then
    "RN ≥35 semanas com fatores agravantes: reduzir o limiar de fototerapia em 2 mg/dL."
  else "RN <35 semanas com fatores agravantes: usar o limite inferior da faixa da Tabela 10."

private def calculateTherapy (input : Input) : Option TherapyResult :=
  if input.protocol == .aap then do
    let curves ← aapCurves input.ga input.risk (input.risingOnPhototherapy.getD false)
    let photo ← thresholdAt curves.phototherapy input.sampleHours
    let exchange ← thresholdAt curves.exchange input.sampleHours
    return {
      photo
      exchange
      escalation := some (aapEscalationThreshold exchange)
    }
  else do
    let bucket ← if input.ga < termTableGa then
      pretermBucketAt input.ga input.birthDays input.completedDays
      else some (sbpBucket input.ga)
    let curves := sbpBaseCurves bucket input.risk
    let photoTenths ← thresholdAt curves.phototherapy input.sampleHours
    let exchange ← thresholdAt curves.exchange input.sampleHours
    let photo := photoTenths - sbpTermReductionTenths bucket input.risk
    return {
      photo
      exchange
      bucket := some bucket
      riskNote := some (clinicalRiskNote bucket input.risk)
      suspensionThreshold := suspensionThreshold input.ga input.sampleHours photo input.underTherapy
    }

private def clinicalProtocolLabel : Protocol → String
  | .aap => "AAP 2022"
  | .sbp => "SBP"
  | .bhutani => "Bhutani"

def requiresSerumConfirmation (protocol : Protocol) (measure : MeasureType) (urgency : Urgency)
    (underTherapy : Bool) : Bool :=
  measure == .btc && (protocol == .sbp || urgency != .safe || underTherapy)

theorem sbp_confirmation_iff_transcutaneous (measure : MeasureType) (urgency : Urgency)
    (underTherapy : Bool) :
    requiresSerumConfirmation .sbp measure urgency underTherapy = true ↔ measure = .btc := by
  cases measure <;> simp [requiresSerumConfirmation]

private def aapCurveOrderCheck (ga : Nat) (risk : Risk) : Bool :=
  match aapCurves ga risk false with
  | some curves =>
    match curves.phototherapy.toList, curves.exchange.toList with
    | photo :: ps, exchange :: es =>
      photo.hour == 1 && exchange.hour == 1 && orderedTherapyPoints photo exchange ps es
    | _, _ => false
  | none => false

set_option maxRecDepth 8192 in
set_option maxHeartbeats 12000000 in
private theorem aap_ordered_knots (ga : Nat) (risk : Risk) (inScope : 35 ≤ ga) :
    aapCurveOrderCheck ga risk = true := by
  have capped : aapCurves ga risk false = aapCurves (min ga 40) risk false := by
    rw [aap_curve_selection_uses_gestational_caps_and_risk, aap_curve_selection_uses_gestational_caps_and_risk]
    cases risk <;> simp [Nat.min_assoc]
  unfold aapCurveOrderCheck
  rw [capped]
  have casesGa : min ga 40 = 35 ∨ min ga 40 = 36 ∨ min ga 40 = 37 ∨ min ga 40 = 38 ∨
      min ga 40 = 39 ∨ min ga 40 = 40 := by omega
  rcases casesGa with eq | eq | eq | eq | eq | eq <;> rw [eq] <;> cases risk <;>
    rw [aap_curve_selection_uses_gestational_caps_and_risk] <;>
    simp only [reduceCtorEq, or_false, Bool.false_eq_true, ite_true, ite_false,
      aapPhotoNoRisk, aapPhotoRisk, aapExchangeNoRisk, aapExchangeRisk,
      ← Array.find?_toList, List.find?_cons, Nat.min_def, Nat.reduceLeDiff, Nat.reduceBEq,
      Option.bind_eq_bind, Option.bind_some, hourly, Array.toList_mapIdx] <;>
    simp (config := {maxSteps := 100000}) only [List.mapIdx_eq_zipIdx_map, List.zipIdx_cons,
      List.zipIdx_nil, List.map_cons, List.map_nil, Nat.reduceAdd] <;>
    simp (config := {maxSteps := 100000}) only [orderedTherapyPoints, Nat.reduceBEq,
      Nat.reduceLeDiff, decide_true, Bool.true_and, List.all_cons, List.all_nil]

private theorem aap_off_phototherapy_threshold_order (ga : Nat) (risk : Risk) (age : ExactRat)
    (inScope : 35 ≤ ga) (started : age.ge (.ofNat 1) = true)
    (curves : TherapyCurves) (selected : aapCurves ga risk false = some curves)
    (photo exchange : Nat) (hPhoto : thresholdAt curves.phototherapy age = some photo)
    (hExchange : thresholdAt curves.exchange age = some exchange) : photo ≤ exchange := by
  have checked := aap_ordered_knots ga risk inScope
  simp only [aapCurveOrderCheck, selected] at checked
  cases ps : curves.phototherapy.toList with
  | nil => simp [ps] at checked
  | cons firstPhoto tailPhoto =>
    cases es : curves.exchange.toList with
    | nil => simp [ps, es] at checked
    | cons firstExchange tailExchange =>
      simp only [ps, es, Bool.and_eq_true, beq_iff_eq] at checked
      obtain ⟨⟨pHour, eHour⟩, values⟩ := checked
      have pOrder : curves.phototherapy.toList.Pairwise (fun a b => a.hour < b.hour) := by
        apply ordered_curve_list
        exact aap_selected_curves_are_ordered ga risk false curves selected |>.1
      have eOrder : curves.exchange.toList.Pairwise (fun a b => a.hour < b.hour) := by
        apply ordered_curve_list
        exact aap_selected_curves_are_ordered ga risk false curves selected |>.2
      have pStart : age.ge (.ofNat firstPhoto.hour) = true := pHour ▸ started
      have eStart : age.ge (.ofNat firstExchange.hour) = true := eHour ▸ started
      rw [threshold_uses_adjacent curves.phototherapy age firstPhoto (by simp [ps]) pOrder pStart] at hPhoto
      rw [threshold_uses_adjacent curves.exchange age firstExchange (by simp [es]) eOrder eStart] at hExchange
      simp only [ps, es, List.drop_succ_cons, List.drop_zero, Option.some.injEq] at hPhoto hExchange
      rw [← hPhoto, ← hExchange]
      exact ordered_therapy_adjacent age firstPhoto firstExchange tailPhoto tailExchange
        (ps ▸ pOrder) (es ▸ eOrder) pStart eStart values

private theorem aap_confirmation_from_thresholds (measure : MeasureType) (value : ExactRat)
    (photo exchange : Nat) (underTherapy : Bool)
    (ordered : underTherapy = false → photo ≤ exchange) :
    let urgency := therapyUrgency .aap measure value photo exchange (some (aapEscalationThreshold exchange))
    requiresSerumConfirmation .aap measure urgency underTherapy = true ↔
      measure = .btc ∧ (value.ge (.ofNat 15) = true ∨
        value.ge (exactTenths (photo - 30)) = true ∨ underTherapy = true) := by
  cases underTherapy
  · have photoOrder := ordered rfl
    have aboveNear (threshold : Nat) (bound : photo - 30 ≤ threshold) :
        value.ge (exactTenths threshold) = true →
        value.ge (exactTenths (photo - 30)) = true := by
      simp [ExactRat.ge, ExactRat.le, exactTenths, ExactRat.ofNat, ExactRat.divPosNat]
      intro ge
      exact Int.le_trans (Int.mul_le_mul_of_nonneg_right (by omega) (Int.natCast_nonneg _)) ge
    by_cases ex : value.ge (exactTenths exchange) = true <;>
      by_cases esc : value.ge (exactTenths (aapEscalationThreshold exchange)) = true <;>
      by_cases phot : value.ge (exactTenths photo) = true <;>
      by_cases fifteen : value.ge (.ofNat 15) = true <;>
      by_cases near : value.ge (exactTenths (photo - 30)) = true <;>
      cases measure <;>
        simp [requiresSerumConfirmation, therapyUrgency, ex, esc, phot, fifteen, near] <;>
        first
        | exact False.elim (near (aboveNear photo (by omega) phot))
        | exact False.elim (near (aboveNear exchange (by omega) ex))
        | exact False.elim (near (aboveNear _ (by unfold aapEscalationThreshold; omega) esc))
  · cases measure <;> simp [requiresSerumConfirmation]

private theorem aap_confirmation_iff_eligible_tcb (input : Input) (result : TherapyResult)
    (protocol : input.protocol = .aap) (eligible : input.protocolDomain)
    (evaluated : calculateTherapy input = some result) :
    let value := ExactRat.ofJsonNum input.total
    let urgency := therapyUrgency input.protocol input.measure value result.photo result.exchange result.escalation
    requiresSerumConfirmation input.protocol input.measure urgency input.underTherapy = true ↔
      input.measure = .btc ∧ (value.ge (.ofNat 15) = true ∨
        value.ge (exactTenths (result.photo - 30)) = true ∨ input.underTherapy = true) := by
  simp only [Input.protocolDomain, protocol] at eligible
  simp only [calculateTherapy, protocol, beq_self_eq_true, ite_true] at evaluated
  cases selected : aapCurves input.ga input.risk (input.risingOnPhototherapy.getD false) with
  | none => simp [selected] at evaluated
  | some curves =>
    cases p : thresholdAt curves.phototherapy input.sampleHours <;>
      cases e : thresholdAt curves.exchange input.sampleHours <;>
      simp [selected, p, e] at evaluated
    subst result
    rw [protocol]
    apply aap_confirmation_from_thresholds
    intro off
    have noRising : input.risingOnPhototherapy.getD false = false := by
      cases recorded : input.risingOnPhototherapy with
      | none => rfl
      | some flag =>
        cases flag
        · rfl
        · simpa [off] using eligible.2.2.2 recorded
    rw [noRising] at selected
    have started : input.sampleHours.ge (.ofNat 1) = true := by
      have notBefore := eligible.2.1
      simp [ExactRat.lt, ExactRat.ge, ExactRat.le] at notBefore ⊢
      omega
    exact aap_off_phototherapy_threshold_order _ _ _ eligible.1 started _ selected _ _ p e

private def therapyInterpretation (input : Input) (result : TherapyResult) (urgency : Urgency)
    (suspension : Option Suspension) : ClinicalInterpretation := Id.run do
  let protocolLabel := clinicalProtocolLabel input.protocol
  let tcb := input.measure == .btc
  let critical := urgency == .exchange || urgency == .escalation
  let confirmation := requiresSerumConfirmation input.protocol input.measure urgency input.underTherapy
  let monitoring := input.protocol == .sbp && input.underTherapy && !critical
  let label :=
    if confirmation then
      if critical then "avaliação neonatal urgente e confirmação sérica imediata"
      else "confirmar com bilirrubina sérica"
    else if monitoring then (suspension.getD .notApplicable).label
    else urgency.label input.protocol
  let recommendations :=
    if confirmation then
      if critical then #[
        "Acionar avaliação neonatal urgente e colher BST imediatamente. BTc isolada não confirma o critério terapêutico.",
        "Usar a BST e a avaliação clínica para definir fototerapia intensiva, escalonamento ou exsanguineotransfusão conforme o protocolo."
      ]
      else if urgency == .phototherapy then #[
        s!"{protocolLabel}: BTc atingiu ou ultrapassou o limiar de fototerapia. Confirmar imediatamente com BST antes de classificar a indicação terapêutica."
      ]
      else #["Medir bilirrubina sérica total (BST) e reavaliar conforme o protocolo e o contexto clínico."]
    else if monitoring then
      match suspension.getD .notApplicable with
      | .review => #["A BST atinge o limiar de início e está no intervalo de suspensão. Reavaliar a fototerapia em curso com a tendência da BST, o exame clínico e os agravantes antes de decidir a conduta."]
      | .eligible => #["A BST atende ao critério numérico de suspensão. Reavaliar com a tendência sérica e os agravantes antes de suspender."]
      | .continue => #["Manter fototerapia e reavaliar com a evolução clínica e os valores seriados de BST."]
      | .notApplicable => #["Reavaliar a fototerapia em curso. A avaliação de suspensão não está disponível para esta amostra."]
    else match urgency with
    | .exchange => if input.protocol == .sbp then #[
      "Acionar neonatologia imediatamente. Considerar sinais de encefalopatia e resposta à fototerapia na decisão de exsanguineotransfusão; a tabela informa o limiar numérico."
    ] else #[
      s!"{protocolLabel}: limiar de exsanguineotransfusão atingido. Escalonar imediatamente o atendimento neonatal.",
      "Iniciar ou intensificar fototerapia enquanto a equipe prepara suporte avançado e terapêutica definitiva."
    ]
    | .escalation => #[
      s!"{protocolLabel}: limiar de escalonamento atingido, 2 mg/dL abaixo da exsanguineotransfusão. Tratar como emergência médica neonatal.",
      "Iniciar fototerapia intensiva e hidratação intravenosa, colher exames STAT e acionar neonatologia para transferência urgente à UTI neonatal capaz de realizar exsanguineotransfusão."
    ]
    | .phototherapy => #[
      s!"{protocolLabel}: limiar terapêutico atingido. Iniciar ou intensificar fototerapia conforme o protocolo aplicável."
    ]
    | .caution => #[
      s!"{protocolLabel}: bilirrubina próxima ao limiar terapêutico. Repetir a dosagem sérica e reavaliar em curto intervalo."
    ]
    | .safe => #[
      if tcb then
        "BTc abaixo da zona de risco iminente no cenário informado. A dosagem sérica não é obrigatória se não houver outros alarmes clínicos."
      else
        "BST abaixo dos limiares terapêuticos no cenário informado. Acompanhar a evolução clínica conforme rotina neonatal."
    ]
  let mut warnings := #[]
  if confirmation then
    warnings := warnings.push ⟨if critical then .danger else .caution,
      "Use BST para confirmar o resultado transcutâneo em zona de alerta ou durante fototerapia. Sinais clínicos graves exigem avaliação imediata."⟩
  if input.protocol == .sbp && tcb && input.underTherapy then
    warnings := warnings.push ⟨.caution,
      "A decisão de suspensão da fototerapia requer BST; BTc não deve ser usada para declarar elegibilidade de suspensão."⟩
  if input.protocol == .sbp && input.ga < 35 then
    warnings := warnings.push ⟨.caution,
      "A Tabela 10 indica fototerapia profilática até 12 h nos RN ≤1.000 g ou IG ≤26 semanas, independentemente deste limiar. Evitar irradiância alta em RN de extremo baixo peso."⟩
  if let some note := result.riskNote then
    warnings := warnings.push ⟨.info, note⟩
  warnings := warnings.push ⟨if critical then .danger else if urgency == .phototherapy then .caution else .info,
    "Integrar o resultado ao exame clínico, idade gestacional, idade em horas e fatores de risco do recém-nascido."⟩
  return {
    severity := if critical then .critical else if urgency == .phototherapy then .high
      else if confirmation || monitoring then .moderate else .low
    summary := s!"{protocolLabel}: {label} aos {ageString input.age}h de vida."
    recommendationLevel := if critical then .urgent
      else if !monitoring && urgency == .phototherapy then .recommend else .consider
    recommendations
    warnings
  }

private def bhutaniInterpretation (input : Input) (zone : Zone) : ClinicalInterpretation :=
  let recommendations := match zone with
    | .high => #[
      "Zona de alto risco no nomograma de Bhutani. Reavaliar imediatamente e checar a curva terapêutica correspondente.",
      "Se houver perspectiva de alta, preferir observação prolongada ou repetição de bilirrubina em curto intervalo."
    ]
    | .highIntermediate => #[
      "Risco intermediário-alto no nomograma. Repetir bilirrubina em 12 a 24 horas e alinhar seguimento antes da alta."
    ]
    | .lowIntermediate => #[
      "Risco intermediário-baixo no nomograma. Organizar seguimento ambulatorial e reavaliação pediátrica programada."
    ]
    | .indeterminate => #["A amostra cai dentro da margem de leitura de uma linha na figura publicada. Confira o ponto no nomograma original e planeje o seguimento clínico."]
    | .low => #["Zona de baixo risco no nomograma. Manter seguimento conforme protocolo institucional e contexto clínico."]
  {
    severity := if zone == .high then .high else if zone == .highIntermediate || zone == .indeterminate then .moderate else .low
    summary := s!"Bhutani: {zone.label} aos {ageString input.age}h de vida (leitura gráfica aproximada)."
    recommendationLevel := if zone == .high then .recommend else .consider
    recommendations
    warnings := #[
      ⟨.info, "O nomograma de Bhutani estratifica risco de hiperbilirrubinemia, mas não substitui os limiares terapêuticos AAP/SBP."⟩,
      ⟨.caution, bhutaniApplicability⟩,
      ⟨.info, "Correlacione o resultado com idade pós-natal, exame clínico, fatores de risco e plano de alta do recém-nascido."⟩
    ]
  }

private def optJson (f : α → Value) (value : Option α) : Value := (value.map f).getD .null

private def therapyJson (input : Input) (result : TherapyResult) (risk : RiskSelection) : Value :=
  let exactTotal := ExactRat.ofJsonNum input.total
  let urgency := therapyUrgency input.protocol input.measure exactTotal result.photo result.exchange result.escalation
  let suspension := result.bucket.map fun _ =>
    suspensionStatus exactTotal input.measure result.suspensionThreshold urgency
  let delta := fun threshold => formatDelta (input.total.toFloat - thresholdValue threshold)
  let screening := if input.measure == .btc
    then #[("requiresSerumConfirmation", .bool (requiresSerumConfirmation input.protocol input.measure urgency input.underTherapy))] else #[]
  .obj (#[
    ("protocol", .str input.protocol.toString), ("bhutaniThresholds", .null),
    ("urgency", .str urgency.toString), ("zone", .null),
    ("primaryDeltaLabel", .str (delta result.photo)),
    ("secondaryDeltaLabel", .str (delta result.exchange)),
    ("activePhototherapyThreshold", tenthsJson result.photo),
    ("activeEscalationThreshold", optJson tenthsJson result.escalation),
    ("activeExchangeThreshold", tenthsJson result.exchange),
    ("gaBucket", optJson (Value.str ∘ SbpBucket.toString) result.bucket),
    ("riskAdjustmentNote", optJson Value.str result.riskNote),
    ("suspensionThreshold", optJson tenthsJson result.suspensionThreshold),
    ("suspensionStatus", optJson (Value.str ∘ Suspension.toString) suspension),
    ("latestMeasurement", input.latestMeasurementJson),
    ("interpretation", (therapyInterpretation input result urgency suspension).toJson)
  ] ++ risk.outputFields ++ screening)

set_option maxHeartbeats 1200000 in
private theorem therapy_json_encodes_selected_thresholds_and_urgency (input : Input) (result : TherapyResult)
    (risk : RiskSelection) :
    let json := therapyJson input result risk
    let urgency := therapyUrgency input.protocol input.measure (.ofJsonNum input.total)
      result.photo result.exchange result.escalation
    json.getField? "activePhototherapyThreshold" = some (tenthsJson result.photo) ∧
    json.getField? "activeExchangeThreshold" = some (tenthsJson result.exchange) ∧
    json.getField? "activeEscalationThreshold" = some (optJson tenthsJson result.escalation) ∧
    json.getStr? "urgency" = some urgency.toString ∧
    json.getField? "suspensionThreshold" = some (optJson tenthsJson result.suspensionThreshold) := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩ <;>
    cases factors : risk.fromFactors <;> cases measure : input.measure <;>
    simp only [therapyJson, RiskSelection.outputFields, factors, measure, Value.getStr?, Value.getField?] <;> rfl

def bhutaniZoneResult (zone : Zone) (latestMeasurement interpretation : Value) : Value :=
  .obj #[
    ("protocol", .str "bhutani"),
    ("bhutaniThresholds", .null),
    ("urgency", .null), ("zone", .str zone.toString), ("primaryDeltaLabel", .str zone.deltaLabel),
    ("secondaryDeltaLabel", .null), ("activePhototherapyThreshold", .null),
    ("activeEscalationThreshold", .null), ("activeExchangeThreshold", .null),
    ("gaBucket", .null), ("riskAdjustmentNote", .null),
    ("suspensionThreshold", .null), ("suspensionStatus", .null),
    ("latestMeasurement", latestMeasurement),
    ("interpretation", interpretation)
  ]

theorem bhutani_zone_result_has_no_therapy_thresholds (zone : Zone) (measurement interpretation : Value) :
    let result := bhutaniZoneResult zone measurement interpretation
    result.getField? "urgency" = some .null ∧
    result.getField? "activePhototherapyThreshold" = some .null ∧
    result.getField? "activeEscalationThreshold" = some .null ∧
    result.getField? "activeExchangeThreshold" = some .null := by
  exact ⟨rfl, rfl, rfl, rfl⟩

private def bhutaniJson (input : Input) : Option Value := do
  let p40 ← thresholdAt (percentileCurve (·.p40)) input.sampleHours
  let p75 ← thresholdAt (percentileCurve (·.p75)) input.sampleHours
  let p95 ← thresholdAt (percentileCurve (·.p95)) input.sampleHours
  let zone := bhutaniZone (ExactRat.ofJsonNum input.total) p40 p75 p95
  return bhutaniZoneResult zone input.latestMeasurementJson (bhutaniInterpretation input zone).toJson

private def curveJson (curve : Curve) : Value :=
  .obj (curve.map fun point => (toString point.hour, tenthsJson point.tenths))

private def bhutaniChartJson : Value :=
  .obj #[("operation", .str "chart"), ("protocol", .str "bhutani"),
    ("bhutaniData", .arr (bhutaniPoints.map PercentilePoint.toJson)), ("applicability", .str bhutaniApplicability)]

private def pretermChartPoint (weeks : Nat) (birthDays : Option Nat) (risk : Risk)
    (photo : Bool) (hour : Nat) : Option ThresholdPoint := do
  let bucket ← pretermBucketAt weeks birthDays (hour / 24)
  let curves := sbpBaseCurves bucket risk
  let point ← (if photo then curves.phototherapy else curves.exchange)[0]?
  return ⟨hour, point.tenths⟩

private def pretermChart (weeks : Nat) (birthDays : Option Nat) (risk : Risk) : TherapyCurves :=
  let hours := Array.range (sbpMaximumHours + 1)
  ⟨hours.filterMap (pretermChartPoint weeks birthDays risk true),
    hours.filterMap (pretermChartPoint weeks birthDays risk false)⟩

private theorem preterm_bucket_below_term (weeks : Nat) (days : Option Nat) (postnatal : Nat)
    (bucket : SbpBucket) (selected : pretermBucketAt weeks days postnatal = some bucket) :
    bucket ≠ .weeks35to37 ∧ bucket ≠ .atLeast38 := by
  unfold pretermBucketAt at selected
  dsimp only at selected
  split at selected
  · rename_i accepted
    have firstBefore : correctedWeeks weeks (days.getD 0) postnatal < 35 := by
      cases days with
      | none =>
        exact Nat.lt_of_le_of_lt (correctedWeeks_mono_day weeks 0 6 postnatal (by decide)) accepted.1
      | some days => exact accepted.1
    simp only [Option.some.injEq] at selected
    rw [← selected]
    by_cases a : correctedWeeks weeks (days.getD 0) postnatal < 28 <;>
      by_cases b : correctedWeeks weeks (days.getD 0) postnatal ≤ 29 <;>
      by_cases c : correctedWeeks weeks (days.getD 0) postnatal ≤ 31 <;>
      by_cases d : correctedWeeks weeks (days.getD 0) postnatal ≤ 33 <;>
      by_cases e : correctedWeeks weeks (days.getD 0) postnatal = 34 <;>
      simp [sbpBucket, a, b, c, d, e] <;> omega
  · contradiction

private theorem constant_curve_lookup (tenths : Nat) (age : ExactRat)
    (nonnegative : age.lt (.ofNat 0) = false) :
    thresholdAt (constantCurve tenths) age = some tenths := by
  by_cases start : atHour age 0 = true <;> by_cases finish : age.ge (.ofNat sbpMaximumHours) = true <;>
    simp [thresholdAt, constantCurve, nonnegative, start, finish,
      adjacentThreshold, segmentThreshold, linearInterpolateScaled]

private theorem preterm_point_threshold (bucket : SbpBucket) (risk : Risk) (age : ExactRat)
    (nonnegative : age.lt (.ofNat 0) = false)
    (notEarlyTerm : bucket ≠ .weeks35to37) (notTerm : bucket ≠ .atLeast38) :
    let curves := sbpBaseCurves bucket risk
    thresholdAt curves.phototherapy age = curves.phototherapy[0]?.map ThresholdPoint.tenths ∧
    thresholdAt curves.exchange age = curves.exchange[0]?.map ThresholdPoint.tenths ∧
    sbpTermReductionTenths bucket risk = 0 := by
  cases bucket <;> cases risk <;>
    simp [sbpBaseCurves, pretermCurves, constant_curve_lookup, nonnegative, sbpTermReductionTenths] at * <;>
    simp [constantCurve]

private theorem preterm_chart_agrees_with_integer_hours (input : Input) (hour : Nat) (within : hour ≤ 168)
    (protocol : input.protocol = .sbp) (preterm : input.ga < 35)
    (sample : atHour input.sampleHours hour = true) (result : TherapyResult)
    (evaluated : calculateTherapy input = some result) :
    (⟨hour, result.photo⟩ : ThresholdPoint) ∈ (pretermChart input.ga input.birthDays input.risk).phototherapy ∧
    (⟨hour, result.exchange⟩ : ThresholdPoint) ∈ (pretermChart input.ga input.birthDays input.risk).exchange := by
  have numerator : input.sampleHours.num = Int.ofNat (hour * input.sampleHours.den) :=
    beq_iff_eq.mp sample
  have nonnegative : input.sampleHours.lt (.ofNat 0) = false := by
    simp [ExactRat.lt, ExactRat.ofNat, numerator, Int.mul_nonneg]
  have days : input.completedDays = hour / 24 := by
    unfold Input.completedDays
    rw [numerator]
    change hour * input.sampleHours.den / (24 * input.sampleHours.den) = hour / 24
    exact Nat.mul_div_mul_right _ _ input.sampleHours.denPos
  have ga : input.ga < termTableGa := preterm
  simp only [calculateTherapy, protocol, ga, ite_true, days] at evaluated
  cases selection : pretermBucketAt input.ga input.birthDays (hour / 24) with
  | none => simp [selection] at evaluated
  | some bucket =>
    obtain ⟨h1, h2⟩ := preterm_bucket_below_term _ _ _ bucket selection
    have ⟨photo, exchange, reduction⟩ := preterm_point_threshold bucket input.risk input.sampleHours nonnegative h1 h2
    cases p : (sbpBaseCurves bucket input.risk).phototherapy[0]? <;>
      cases e : (sbpBaseCurves bucket input.risk).exchange[0]? <;>
      simp [selection, photo, exchange, reduction, p, e] at evaluated
    subst result
    constructor <;> change _ ∈ (Array.range (sbpMaximumHours + 1)).filterMap _ <;>
      rw [Array.mem_filterMap] <;> refine ⟨hour, ?_, ?_⟩
    all_goals first
      | exact Array.mem_range.mpr (Nat.lt_succ_of_le within)
      | simp [pretermChartPoint, selection, p, e]

private def chartJson (input : Value) (protocol : Protocol) (risk : RiskSelection) : Option Value := do
  let ga ← parseGa input
  let curves ← if protocol == .aap then do
      guard (ga ≥ termTableGa)
      aapCurves ga risk.group (input.getBool? "risingOnPhototherapy" == some true)
    else if ga < termTableGa then do
      let days := input.getInt? "birthGestationalDays"
      guard (days.any (fun d => 0 ≤ d && d ≤ 6))
      pure (pretermChart ga (days.map Int.toNat) risk.group)
    else some (sbpChartCurves (sbpBucket ga) risk.group)
  return .obj (#[
    ("operation", .str "chart"), ("protocol", .str protocol.toString),
    ("phototherapy", curveJson curves.phototherapy), ("exchange", curveJson curves.exchange)
  ] ++ risk.outputFields)

def verification : VerificationReport := {
  status := .domainVerified
  provenProperties := #[
    "O cálculo preserva os pontos da tabela e os segmentos constantes. Interpola e arredonda aos décimos em aritmética racional.",
    "O escalonamento AAP fica 2 mg/dL abaixo da exsanguineotransfusão. A classificação prioriza os limiares de maior gravidade.",
    "A linha dos dias 5–7 da SBP começa em 120 h. O ajuste de risco de termo mantém a curva de exsanguineotransfusão.",
    "A idade corrigida progride uma semana a cada sete dias. A BTc não declara elegibilidade para suspender fototerapia.",
    "No nomograma de Bhutani, a margem de leitura de qualquer linha dá zona indeterminada. Com 35 semanas, o peso mínimo é 2.500 g.",
    "Um fator presente define risco. A ausência de fatores só define o outro grupo quando confirmada explicitamente.",
    "A seleção AAP usa os limites de IG de cada tabela. Os pontos do gráfico AAP e as horas inteiras do gráfico SBP pré-termo concordam com a avaliação.",
    "Os resultados de tratamento expõem os limiares calculados. Os percentis de Bhutani permanecem ordenados entre os pontos tabulados."
  ]
  unverifiedScope := #[
    "Os limiares AAP são consenso da diretriz. A transcrição das 5.142 células é objeto de conferência documental. Os teoremas não estabelecem a exatidão dessa transcrição, a calibração da coorte nem o prognóstico individual.",
    "Entre horários tabulados, a interpolação é uma convenção do aplicativo. A SBP não fornece uma fórmula contínua.",
    "A zona de Bhutani usa leitura aproximada da figura 2 pré-alta e margem gráfica de 1 mg/dL. A figura não fornece percentis numéricos horários exatos.",
    "As tabelas apoiam a comparação numérica. Sinais de encefalopatia, indicação profilática, seguimento e tempo de tratamento requerem avaliação da equipe neonatal."
  ]
}

private def invalidReason : String := "Entrada inválida para avaliação de bilirrubina neonatal."
private def unavailableChart : String := "A curva selecionada não está disponível."

private def riskConfirmationMessage : Protocol → String
  | .aap => "Confirme os fatores de risco de neurotoxicidade ou sua ausência."
  | .sbp => "Confirme os fatores agravantes ou sua ausência."
  | .bhutani => invalidReason

def evaluate (raw : Value) : Value := Id.run do
  let isChart := raw.getStr? "operation" == some "chart"
  if (raw.getField? "operation").isSome && !isChart then
    return errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Operação inválida. Use chart para consultar as curvas ou omita a operação para avaliar uma medição."
  let invalid := errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" (if isChart then unavailableChart else invalidReason)
  let some protocol := (raw.getStr? "protocol").bind Protocol.parse | return invalid
  if isChart && protocol == .bhutani then
    return okEnvelope calculatorId clinicalVersion verification bhutaniChartJson
  let risk ← match readRisk protocol raw with
    | .ok risk => pure risk
    | .error .invalid => return invalid
    | .error .needsConfirmation =>
      let message := riskConfirmationMessage protocol
      return errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" message #[("risk", message)]
  if isChart then
    if protocol == .sbp && (raw.getInt? "ga").any (· < 35) && (raw.getField? "birthGestationalDays").isNone then
      let message := "Informe os dias adicionais de gestação ao nascer para traçar a evolução da idade corrigida."
      return errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" message #[("birthGestationalDays", message)]
    if let some chart := chartJson raw protocol risk then
      return okEnvelope calculatorId clinicalVersion verification chart
    return invalid
  let some input := parseInput protocol risk.group raw
    | return errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" invalidReason
  let fieldErrors := input.scopeErrors
  if let some (_, message) := fieldErrors[0]? then
    return errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" s!"{invalidReason} {message}" fieldErrors
  if input.protocol == .bhutani then
    if let some result := bhutaniJson input then
      return okEnvelope calculatorId clinicalVersion verification result
    return errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Não há percentis de Bhutani disponíveis para a idade informada."
  else
    if let some result := calculateTherapy input then
      return okEnvelope calculatorId clinicalVersion verification (therapyJson input result risk)
    return errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Não há limiares disponíveis no protocolo para a idade informada. Ausência de limiar não significa baixo risco."

private theorem evaluate_success_iff_protocol_chart_domain (raw : Value)
    (chart : raw.getStr? "operation" = some "chart") :
    (evaluate raw).getBool? "ok" = some true ↔
      ((raw.getStr? "protocol").bind Protocol.parse = some .bhutani) ∨
      ∃ protocol risk result,
        (raw.getStr? "protocol").bind Protocol.parse = some protocol ∧
        protocol ≠ .bhutani ∧ readRisk protocol raw = .ok risk ∧
        (protocol = .sbp → (raw.getInt? "ga").any (· < 35) = true →
          (raw.getField? "birthGestationalDays").isSome = true) ∧
        chartJson raw protocol risk = some result := by
  cases parsed : (raw.getStr? "protocol").bind Protocol.parse with
  | none => simp [evaluate, chart, parsed]
  | some protocol =>
    cases protocol with
    | bhutani => simp [evaluate, chart, parsed]
    | aap =>
      cases read : readRisk .aap raw with
      | error reason => cases reason <;> simp [evaluate, chart, parsed, read]
      | ok risk =>
        cases data : chartJson raw .aap risk <;> simp [evaluate, chart, parsed, read, data]
    | sbp =>
      cases read : readRisk .sbp raw with
      | error reason => cases reason <;> simp [evaluate, chart, parsed, read]
      | ok risk =>
        cases preterm : (raw.getInt? "ga").any (· < 35) <;>
        cases days : raw.getField? "birthGestationalDays" <;>
        cases data : chartJson raw .sbp risk <;>
          simp [evaluate, chart, parsed, read, data, preterm, days]

private theorem evaluate_success_iff_protocol_measurement_domain (raw : Value)
    (measurement : raw.getField? "operation" = none) :
    (evaluate raw).getBool? "ok" = some true ↔
      ∃ protocol risk input,
        (raw.getStr? "protocol").bind Protocol.parse = some protocol ∧
        readRisk protocol raw = .ok risk ∧ parseInput protocol risk.group raw = some input ∧
        input.protocolDomain ∧
        (if input.protocol = .bhutani then (bhutaniJson input).isSome else (calculateTherapy input).isSome) = true := by
  simp only [← scope_errors_iff_protocol_domain]
  have noChart : raw.getStr? "operation" = none := by simp [Value.getStr?, measurement]
  cases parsed : (raw.getStr? "protocol").bind Protocol.parse with
  | none => simp [evaluate, measurement, noChart, parsed]
  | some protocol =>
    cases read : readRisk protocol raw with
    | error reason => cases reason <;> simp [evaluate, measurement, noChart, parsed, read]
    | ok risk =>
      cases parsedInput : parseInput protocol risk.group raw with
      | none => simp [evaluate, measurement, noChart, parsed, read, parsedInput]
      | some input =>
        cases errors : input.scopeErrors[0]? with
        | some error =>
          rcases error with ⟨field, message⟩
          have nonempty : input.scopeErrors ≠ #[] := by
            intro empty
            simp [empty] at errors
          simp [evaluate, measurement, noChart, parsed, read, parsedInput, errors, nonempty]
        | none =>
          have empty : input.scopeErrors = #[] := by simpa using errors
          cases p : input.protocol <;>
            cases b : bhutaniJson input <;> cases t : calculateTherapy input <;>
            simp [evaluate, measurement, noChart, parsed, read, parsedInput, empty, p, b, t]

private theorem successful_bhutani_measurement_uses_only_zone (input : Input) (json : Value)
    (valid : bhutaniJson input = some json) :
    (∃ zone, json.getStr? "zone" = some (Zone.toString zone)) ∧
    json.getField? "urgency" = some .null ∧
    json.getField? "activePhototherapyThreshold" = some .null ∧
    json.getField? "activeEscalationThreshold" = some .null ∧
    json.getField? "activeExchangeThreshold" = some .null := by
  unfold bhutaniJson at valid
  cases h40 : thresholdAt (percentileCurve (·.p40)) input.sampleHours <;>
    cases h75 : thresholdAt (percentileCurve (·.p75)) input.sampleHours <;>
    cases h95 : thresholdAt (percentileCurve (·.p95)) input.sampleHours <;>
    simp [h40, h75, h95] at valid
  subst json
  exact ⟨⟨_, rfl⟩, bhutani_zone_result_has_no_therapy_thresholds _ _ _⟩

private def protocolSchema := Schema.stringEnum #["aap", "sbp", "bhutani"]
private def treatmentProtocolSchema := Schema.stringEnum #["aap", "sbp"]
private def measureSchema := Schema.stringEnum #["bst", "btc"]
private def riskSchema := Schema.stringEnum #["noRisk", "risk"]
private def chartOperation := Schema.stringEnum #["chart"]

private def ranged (kind : String) (minimum maximum : Nat) : Value :=
  .obj #[("type", .str kind), ("minimum", Value.ofNat minimum), ("maximum", Value.ofNat maximum)]

private def ageSchema := ranged "number" 0 maximumAgeHours
private def totalSchema := ranged "number" 0 maximumBilirubin
private def nullable (schema : Value) : Value := .obj #[("anyOf", .arr #[schema, Schema.primitive "null"])]
private def variants (options : Array Value) : Value :=
  .obj #[("type", .str "object"), ("anyOf", .arr options)]

private def factorEvidenceSchema (factors : Array String) : Value :=
  Schema.object #[("confirmedAbsent", Schema.boolean),
    ("factors", Schema.object (factors.map fun factor => (factor, Schema.boolean)))]

def inputSchema : Value :=
  let evaluationFields := fun minGa maxGa minAge maxAge measure => #[
    ("ga", ranged "integer" minGa maxGa), ("ageHours", ranged "number" minAge maxAge),
    ("bilirubinTotal", totalSchema), ("measureType", measure), ("isUnderPhototherapy", Schema.boolean)
  ]
  let aapGa := ranged "integer" termTableGa maximumGa
  let chartFields := fun ga => #[("operation", chartOperation), ("ga", ga)]
  let withRisk := fun fields protocols risk optional =>
    Schema.object (fields ++ #[("protocol", protocols), ("risk", risk)]) optional
  let aap := Schema.stringEnum #["aap"]
  let sbp := Schema.stringEnum #["sbp"]
  let bhutani := Schema.stringEnum #["bhutani"]
  let riskInput := fun factors => .obj #[("anyOf", .arr #[riskSchema, factorEvidenceSchema factors])]
  let aapRisk := riskInput aapRiskFactors
  let sbpRisk := riskInput sbpRiskFactors
  let pretermRisk := riskInput sbpPretermFactors
  let days := ("birthGestationalDays", ranged "integer" 0 6)
  let rising := ("risingOnPhototherapy", Schema.boolean)
  let absentOperation := #[("operation", .bool false)]
  variants #[
    withRisk (evaluationFields termTableGa maximumGa aapMinimumHours maximumAgeHours measureSchema)
      aap aapRisk (absentOperation.push rising),
    withRisk (evaluationFields minimumGa (termTableGa - 1) 0 sbpMaximumHours measureSchema)
      sbp pretermRisk (absentOperation.push days),
    withRisk (evaluationFields termTableGa maximumGa sbpTermMinimumHours sbpMaximumHours measureSchema)
      sbp sbpRisk absentOperation,
    withRisk ((evaluationFields termTableGa maximumGa bhutaniMinimumHours bhutaniMaximumHours
      (Schema.stringEnum #["bst"])) ++ #[("birthWeightGrams", Schema.integer), ("cohortConfirmed", .obj #[("type", .str "boolean"), ("description", .str bhutaniApplicability)])])
      bhutani riskSchema absentOperation,
    withRisk (chartFields aapGa) aap aapRisk #[rising],
    withRisk ((chartFields (ranged "integer" minimumGa (termTableGa - 1))).push days) sbp pretermRisk #[],
    withRisk (chartFields aapGa) sbp sbpRisk #[],
    Schema.object #[("operation", chartOperation), ("protocol", bhutani)]
  ]

private def percentileFields := #[
  ("percentile40", Schema.number), ("percentile75", Schema.number), ("percentile95", Schema.number)
]

def resultSchema : Value :=
  let curve := .obj #[("type", .str "object"), ("additionalProperties", Schema.number)]
  variants #[
    Schema.object #[
      ("protocol", protocolSchema), ("bhutaniThresholds", nullable (Schema.object percentileFields)),
      ("urgency", .obj #[
        ("anyOf", .arr #[Schema.stringEnum #["safe", "caution", "phototherapy", "escalation", "exchange"],
          Schema.primitive "null"]),
        ("description", .str "Faixa relativa aos limiares. Para BTc, use requiresSerumConfirmation e interpretation para orientar a confirmação. Na fototerapia em curso, consulte suspensionStatus e interpretation.")
      ]),
      ("zone", nullable (Schema.stringEnum #["low", "lowInter", "highInter", "high", "indeterminate"])),
      ("primaryDeltaLabel", nullable Schema.string), ("secondaryDeltaLabel", nullable Schema.string),
      ("activePhototherapyThreshold", nullable Schema.number), ("activeEscalationThreshold", nullable Schema.number),
      ("activeExchangeThreshold", nullable Schema.number), ("gaBucket", nullable Schema.string),
      ("riskAdjustmentNote", nullable Schema.string), ("suspensionThreshold", nullable Schema.number),
      ("suspensionStatus", nullable (Schema.stringEnum #["not-applicable", "continue", "eligible", "review"])),
      ("latestMeasurement", Schema.object #[
        ("id", Schema.string), ("ageHours", ageSchema), ("value", totalSchema),
        ("unit", Schema.stringEnum #["mg/dL"]), ("type", measureSchema)
      ]),
      ("interpretation", ClinicalInterpretation.schema)
    ] #[("risk", riskSchema), ("requiresSerumConfirmation", Schema.boolean)],
    Schema.object #[
      ("operation", chartOperation), ("protocol", treatmentProtocolSchema),
      ("phototherapy", curve), ("exchange", curve)
    ] #[("risk", riskSchema)],
    Schema.object #[
      ("operation", chartOperation), ("protocol", Schema.stringEnum #["bhutani"]),
      ("bhutaniData", Schema.array (Schema.object (percentileFields.push ("hour", Schema.integer)))),
      ("applicability", Schema.string)
    ]
  ]

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Kemper et al. Pediatrics 2022;150(3):e2022058859, suplementos 1 a 4. https://doi.org/10.1542/peds.2022-058859"
      url := "https://doi.org/10.1542/peds.2022-058859"
      version := "Ano(s) explicitado(s) na referência: 2022" },
    { id := "reference-2"
      citation := "Sociedade Brasileira de Pediatria. Hiperbilirrubinemia indireta no período neonatal. 2021, tabelas 9–10. https://www.sbp.com.br/fileadmin/user_upload/23176c-MO_Hiperbilirrubinemia_indireta_periodo_neo.pdf"
      url := "https://www.sbp.com.br/fileadmin/user_upload/23176c-MO_Hiperbilirrubinemia_indireta_periodo_neo.pdf"
      version := "SBP, Hiperbilirrubinemia indireta no período neonatal, 2021"
      artifact := none },
    { id := "reference-3"
      citation := "Bhutani, Johnson e Sivieri. Pediatrics 1999;103(1):6–14. https://doi.org/10.1542/peds.103.1.6"
      url := "https://doi.org/10.1542/peds.103.1.6"
      version := "Ano(s) explicitado(s) na referência: 1999" },
    { id := "bhutani-figure"
      citation := "Figura original de Bhutani et al. reproduzida com autorização da AAP. Fig. 1 em Baylor University Medical Center Proceedings 2005;18:217–219. https://pmc.ncbi.nlm.nih.gov/articles/PMC1200728/#F1"
      url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC1200728/#F1"
      version := "Reprodução autorizada da figura 2 de Pediatrics 1999;103:9" },
    { id := "bhutani-population-review"
      citation := "NICE CG98.1. Addendum neonatal jaundice, 2016. Apêndice G, extração da coorte de Bhutani. https://www.nice.org.uk/guidance/cg98/evidence/addendum-pdf-2490921037"
      url := "https://www.nice.org.uk/guidance/cg98/evidence/addendum-pdf-2490921037"
      version := "CG98.1, atualização 2016, apêndice G" }
  ]
  claims := #[
    { id := "aap-tables"
      kind := .formula
      statement := "As tabelas AAP 1–4 fornecem curvas horárias de fototerapia e exsanguineotransfusão por gestação e risco."
      sources := #[{ sourceId := "reference-1", locator := "Tabelas suplementares 1–4, grade Dia × Hora, incluindo as notas de platô" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.aapPhotoNoRisk", "MedCalc.Calculators.NeonatalBilirubin.aapPhotoRisk", "MedCalc.Calculators.NeonatalBilirubin.aapExchangeNoRisk", "MedCalc.Calculators.NeonatalBilirubin.aapExchangeRisk", "MedCalc.Calculators.NeonatalBilirubin.thresholdAt"]
      theorems := #[
        "MedCalc.Calculators.NeonatalBilirubin.hourly_source_value_at_index",
        "MedCalc.Calculators.NeonatalBilirubin.threshold_at_first_tabulated_hour",
        "MedCalc.Calculators.NeonatalBilirubin.threshold_at_tabulated_interior_hour",
        "MedCalc.Calculators.NeonatalBilirubin.threshold_from_last_tabulated_hour",
        "MedCalc.Calculators.NeonatalBilirubin.aap_curve_selection_uses_gestational_caps_and_risk",
        "MedCalc.Calculators.NeonatalBilirubin.evaluate_success_iff_protocol_chart_domain",
        "MedCalc.Calculators.NeonatalBilirubin.ordered_chart_knot_matches_evaluation",
        "MedCalc.Calculators.NeonatalBilirubin.hourly_curves_are_ordered",
        "MedCalc.Calculators.NeonatalBilirubin.aap_selected_chart_knots_match_evaluation",
        "MedCalc.Calculators.NeonatalBilirubin.hourly_table_curves_are_ordered"
      ]
      support := .sourceVerified
      notes := "Conferidas em ordem de tabela, semana, dia e hora as 5.142 células numéricas das 18 curvas. Todas coincidiram em décimos. As provas demonstram que o núcleo conserva o valor armazenado na primeira hora, nas horas interiores ordenadas e no platô a partir da última hora tabulada. A hora 0 está vazia na publicação e a última hora do dia 14 é 359." },
    { id := "interpolation"
      kind := .implementation
      statement := "Entre dois pontos, o módulo interpola linearmente e arredonda ao décimo mais próximo, com empate para cima."
      sources := #[{ sourceId := "reference-2", locator := "Tabela 9, p. 19, idades discretas e intervalo 5–7 dias" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.linearInterpolateScaled", "MedCalc.Calculators.NeonatalBilirubin.segmentThreshold", "MedCalc.Calculators.NeonatalBilirubin.adjacentThreshold", "MedCalc.Calculators.NeonatalBilirubin.thresholdAt"]
      theorems := #[
        "MedCalc.Calculators.NeonatalBilirubin.threshold_rounding_within_half",
        "MedCalc.Calculators.NeonatalBilirubin.exact_lower_knot_uses_published_value",
        "MedCalc.Calculators.NeonatalBilirubin.exact_upper_knot_uses_published_value",
        "MedCalc.Calculators.NeonatalBilirubin.between_adjacent_knots_uses_interpolation",
        "MedCalc.Calculators.NeonatalBilirubin.equal_adjacent_values_remain_constant",
        "MedCalc.Calculators.NeonatalBilirubin.no_threshold_before_first_knot"
      ]
      support := .projectDecision
      notes := "A fonte tabula idades discretas. A conversão contínua entre linhas é uma convenção explícita de apresentação e avaliação." },
    { id := "aap-serum-escalation"
      kind := .recommendation
      statement := "A decisão terapêutica usa BST. BTc ≥15 mg/dL, a até 3 mg/dL abaixo do limiar de fototerapia ou durante fototerapia exige confirmação. O escalonamento começa 2 mg/dL abaixo da exsanguineotransfusão; BST ascendente apesar de fototerapia seleciona a Figura 6 para a exsanguineotransfusão e o escalonamento."
      sources := #[{ sourceId := "reference-1", locator := "Tabela 2, KAS 3, 6, 10, 12–13 e 17–23, Figuras 2, 3, 5 e 6" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.therapyUrgency", "MedCalc.Calculators.NeonatalBilirubin.requiresSerumConfirmation", "MedCalc.Calculators.NeonatalBilirubin.aapEscalationThreshold", "MedCalc.Calculators.NeonatalBilirubin.evaluate"]
      theorems := #[
        "MedCalc.Calculators.NeonatalBilirubin.rising_bst_selects_exchange_risk_curve",
        "MedCalc.Calculators.NeonatalBilirubin.aap_escalation_is_twenty_tenths_below_exchange",
        "MedCalc.Calculators.NeonatalBilirubin.at_or_above_exchange_takes_priority",
        "MedCalc.Calculators.NeonatalBilirubin.aap_escalation_precedes_phototherapy",
        "MedCalc.Calculators.NeonatalBilirubin.therapy_json_encodes_selected_thresholds_and_urgency",
        "MedCalc.Calculators.NeonatalBilirubin.aap_off_phototherapy_threshold_order",
        "MedCalc.Calculators.NeonatalBilirubin.aap_confirmation_iff_eligible_tcb"
      ]
      support := .sourceVerified
      notes := "Conferidos tipo de amostra, fatores adicionais de neurotoxicidade, indicação da curva, limite de escalonamento e necessidade de avaliação neonatal urgente." },
    { id := "sbp-tables"
      kind := .classification
      statement := "A Tabela 9 fixa 15/17 mg/dL para fototerapia e 21/24 para exsanguineotransfusão nos dias 5–7. A Tabela 10 seleciona a faixa pela idade gestacional corrigida."
      sources := #[{ sourceId := "reference-2", locator := "Tabelas 9 e 10, pp. 19–20, seis linhas e cinco intervalos com as respectivas notas" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.correctedWeeks", "MedCalc.Calculators.NeonatalBilirubin.pretermBucketAt", "MedCalc.Calculators.NeonatalBilirubin.sbpChartCurves", "MedCalc.Calculators.NeonatalBilirubin.sbpTermReductionTenths"]
      theorems := #[
        "MedCalc.Calculators.NeonatalBilirubin.sbp_five_to_seven_day_rows",
        "MedCalc.Calculators.NeonatalBilirubin.equal_adjacent_values_remain_constant",
        "MedCalc.Calculators.NeonatalBilirubin.sbp_term_exchange_curve_is_unchanged_by_risk",
        "MedCalc.Calculators.NeonatalBilirubin.corrected_weeks_at_birth",
        "MedCalc.Calculators.NeonatalBilirubin.corrected_weeks_at_seven_days",
        "MedCalc.Calculators.NeonatalBilirubin.preterm_bucket_iff_all_possible_birth_days_agree",
        "MedCalc.Calculators.NeonatalBilirubin.correctedWeeks_mono_day",
        "MedCalc.Calculators.NeonatalBilirubin.sbp_bucket_unchanged_between",
        "MedCalc.Calculators.NeonatalBilirubin.preterm_chart_agrees_with_integer_hours",
        "MedCalc.Calculators.NeonatalBilirubin.preterm_bucket_below_term",
        "MedCalc.Calculators.NeonatalBilirubin.constant_curve_lookup",
        "MedCalc.Calculators.NeonatalBilirubin.preterm_point_threshold"
      ]
      support := .sourceVerified
      notes := "Conferidas as 24 células de termo e os 20 extremos pré-termo. A Tabela 9 usa IG ao nascer. Prematuros usam o limite inferior da Tabela 10 nas condições especificadas, que diferem da lista da Tabela 9." },
    { id := "sbp-suspension"
      kind := .recommendation
      statement := "A suspensão usa BST e limites por idade/IG; no prematuro, fica 2 mg/dL abaixo da indicação de fototerapia."
      sources := #[{ sourceId := "reference-2", locator := "p. 20, parágrafos Até o quinto dia de vida e A partir do 5º dia de vida" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.suspensionStatus", "MedCalc.Calculators.NeonatalBilirubin.suspensionThreshold"]
      theorems := #["MedCalc.Calculators.NeonatalBilirubin.tcb_never_marks_suspension_eligible", "MedCalc.Calculators.NeonatalBilirubin.sbp_suspension_threshold_partition"]
      support := .sourceVerified
      notes := "Conferidos os cortes 11,5, 9,5 e 14 mg/dL, o valor relativo no prematuro e o padrão sérico descrito na p. 8." },
    { id := "sbp-tcb-confirmation"
      kind := .implementation
      statement := "A aba terapêutica SBP pede BST para decisões baseadas em qualquer medida transcutânea."
      sources := #[{ sourceId := "reference-2", locator := "p. 8, Métodos clínico-laboratoriais de triagem; pp. 19–20, Tabelas 9–10" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.requiresSerumConfirmation", "MedCalc.Calculators.NeonatalBilirubin.evaluate"]
      theorems := #["MedCalc.Calculators.NeonatalBilirubin.sbp_confirmation_iff_transcutaneous"]
      support := .projectDecision
      notes := "A diretriz distingue triagem transcutânea e dosagem sérica como padrão ouro. A regra de 3 mg/dL da AAP se aplica apenas à aba americana." },
    { id := "sbp-overlap"
      kind := .implementation
      statement := "Quando os critérios numéricos de início e suspensão se sobrepõem, a interface pede reavaliação da fototerapia em curso."
      sources := #[{ sourceId := "reference-2", locator := "pp. 19–20, Tabelas 9–10 e critérios de suspensão publicados separadamente" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.therapyUrgency", "MedCalc.Calculators.NeonatalBilirubin.suspensionStatus"]
      theorems := #["MedCalc.Calculators.NeonatalBilirubin.sbp_overlap_requires_review", "MedCalc.Calculators.NeonatalBilirubin.critical_urgency_prevents_suspension"]
      support := .projectDecision
      notes := "O módulo trata os 5 dias como 120 horas completas; a apresentação conjunta preserva a prioridade dos critérios de maior urgência." },
    { id := "bhutani-population"
      kind := .domain
      statement := "A coorte pré-alta compreende RN adequados à IG, clinicamente bem, ≥36 semanas e ≥2.000 g ou ≥35 semanas e ≥2.500 g. A medição utilizada é a primeira BST pré-alta entre 18 e 72 horas, antes da fototerapia."
      sources := #[{ sourceId := "reference-3", locator := "p. 7, Methods: Inclusion Criteria e Exclusion Criteria; p. 8, Statistical Analysis; resumo indexado PMID 9917432" }, { sourceId := "bhutani-population-review", locator := "Apêndice G, pp. 303–304, Bhutani (1999), Patient characteristics" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.bhutaniPopulation", "MedCalc.Calculators.NeonatalBilirubin.evaluate"]
      theorems := #[
        "MedCalc.Calculators.NeonatalBilirubin.bhutani_35_week_weight",
        "MedCalc.Calculators.NeonatalBilirubin.evaluate_success_iff_protocol_measurement_domain",
        "MedCalc.Calculators.NeonatalBilirubin.scope_errors_iff_protocol_domain"
      ]
      support := .sourceVerified
      notes := "Conferidos critérios de inclusão/exclusão e a janela de predição de 18–72 h. O resumo indexado confirma primeira BST pré-alta e exclusão por Coombs direto positivo e fototerapia precoce." },
    { id := "bhutani-boundaries"
      kind := .classification
      statement := "A publicação usa P40, P75 e P95 como divisores do risco de uma BST futura alta, sem indicação terapêutica pelas zonas."
      sources := #[{ sourceId := "bhutani-figure", locator := "Figura 1 e legenda, reprodução autorizada da figura 2 de Bhutani p. 9; artigo original p. 10, caso D.F. (P40 de 4,3 mg/dL às 18 h)" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.bhutaniZone", "MedCalc.Calculators.NeonatalBilirubin.bhutaniZoneResult"]
      theorems := #[
        "MedCalc.Calculators.NeonatalBilirubin.bhutani_zones_outside_graphic_margins",
        "MedCalc.Calculators.NeonatalBilirubin.bhutani_zone_result_has_no_therapy_thresholds",
        "MedCalc.Calculators.NeonatalBilirubin.successful_bhutani_measurement_uses_only_zone",
        "MedCalc.Calculators.NeonatalBilirubin.bhutani_percentiles_are_ordered",
        "MedCalc.Calculators.NeonatalBilirubin.round_ratio_of_multiple",
        "MedCalc.Calculators.NeonatalBilirubin.interpolate_as_weighted_sum",
        "MedCalc.Calculators.NeonatalBilirubin.segment_preserves_order",
        "MedCalc.Calculators.NeonatalBilirubin.percentile_adjacent_preserves_order",
        "MedCalc.Calculators.NeonatalBilirubin.bhutani_threshold_order"
      ]
      support := .sourceVerified
      notes := "A figura mostra faixas gráficas. O valor numérico do caso D.F. está no texto da cópia histórica. A série horária exata não foi publicada no artigo." },
    { id := "bhutani-reading"
      kind := .implementation
      statement := "A leitura gráfica arredondada a 0,5 mg/dL só atribui uma zona quando a BST está fora da margem inclusiva de 1 mg/dL de todas as linhas."
      sources := #[{ sourceId := "bhutani-figure", locator := "Figura 1, abscissa 18–72 h e linhas P40/P75/P95" }]
      declarations := #["MedCalc.Calculators.NeonatalBilirubin.bhutaniZone", "MedCalc.Calculators.NeonatalBilirubin.nearBhutaniLine"]
      theorems := #["MedCalc.Calculators.NeonatalBilirubin.near_any_percentile_is_indeterminate", "MedCalc.Calculators.NeonatalBilirubin.above_p95_outside_bands_is_high"]
      support := .projectDecision
      notes := "A faixa acomoda a leitura do traçado e a interpolação. Não corresponde a um intervalo de confiança da coorte. Não são emitidos percentis numéricos exatos por paciente." }
  ]
  publicDocs := #[
    { toolId := some "aap"
      claimIds := #["aap-tables", "interpolation", "aap-serum-escalation"]
      method := "Consulta das curvas AAP 2022 locais de fototerapia e exsanguineotransfusão por idade gestacional, horas de vida e risco adicional."
      population := "RN de 35–45 semanas, entre 1 e 359 h de vida. O módulo não disponibiliza limiares na hora zero."
      variant := "AAP 2022, sem substituir por SBP 2021 ou pelas zonas Bhutani."
      calculation := "Interpolação linear entre horas disponíveis, arredondada a 0,1 mg/dL. A curva depende da IG ao nascer e do risco adicional. A KAS 17 usa a curva inferior de exsanguineotransfusão também quando a BST sobe apesar da fototerapia. Escalonamento = exchange −2 mg/dL; deltas usam bilirrubina menos limiar."
      thresholds := "BST é a medida usada para avaliar os limiares de fototerapia, escalonamento e exsanguineotransfusão. BTc ≥15 ou ≥(fototerapia−3) sinaliza confirmação sérica. Se a BTc alcança a faixa de escalonamento ou exsanguineotransfusão, o resultado orienta avaliação urgente e confirmação imediata."
      interpretation := "O resultado descreve a posição da amostra nas curvas e a necessidade de confirmação/avaliação urgente. Não calcula todo o seguimento pós-alta, rebote ou investigação etiológica."
      limitations := "Não usar para <35 semanas. Fatores de neurotoxicidade além da IG devem ser confirmados; não marcar risco apenas por IG 35–37. As tabelas horárias terminam no 14º dia + 23 h. Para horários fracionários, a interpolação linear e o arredondamento ao décimo são convenções do aplicativo."
      inputs := #[
        { label := "Idade gestacional", unit := "semanas completas" },
        { label := "Idade da amostra", unit := "horas de vida" },
        { label := "Bilirrubina total", unit := "mg/dL" },
        { label := "Tipo de amostra", unit := "BST/BTc" },
        { label := "Fatores adicionais e BST crescente apesar de fototerapia", unit := "ausência/presença confirmada" }
      ]
      sources := #[
        { id := "aap2022"
          reference := .evidence "reference-1" (some "Kemper AR, et al. Clinical Practice Guideline Revision: Management of Hyperbilirubinemia in the Newborn Infant 35 or More Weeks of Gestation. Pediatrics. 2022;150:e2022058859. DOI: 10.1542/peds.2022-058859.") (some "https://publications.aap.org/pediatrics/article-abstract/150/3/e2022058859/188726/Clinical-Practice-Guideline-Revision-Management-of?searchresult=1")
          role := "definition"
          supports := #["method", "population", "thresholds", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Diretriz conferida nas KAS 3, 6, 10 e 17 e nas figuras 2, 3, 5 e 6." },
        { id := "aap-faq"
          reference := .publicContext "AAP. Frequently Asked Questions About the 2022 AAP Guideline on the Management of Hyperbilirubinemia. Atualizada 17/07/2025." (some "https://www.aap.org/en/patient-care/hyperbilirubinemia/frequently-asked-questions-about-the-2022-aap-guideline-on-the-management-of-hyperbilirubinemia/")
          role := "definition"
          supports := #["method", "population", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "FAQ oficial conferida: selecionar curva de risco por fatores adicionais à idade gestacional; seguimento individual e risco de rebote não se reduzem ao limiar atual." },
        { id := "aap-tables"
          reference := .publicContext "AAP. Supplemental Tables 1–4, fototerapia e exsanguineotransfusão (2022)." (some "https://publications.aap.org/pediatrics/article-pdf/150/3/e2022058859/1561263/peds_2022058859.pdf")
          role := "definition"
          supports := #["calculation", "thresholds"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Conferidas todas as células numéricas das 18 curvas do suplemento reproduzido com o artigo." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Todos os 5.142 limiares publicados nas Tabelas Suplementares 1–4 foram confrontados com os pontos da curva gerados pelo núcleo. A confirmação sérica e os critérios de escalonamento foram conferidos nas KAS." } },
    { toolId := some "sbp"
      claimIds := #["sbp-tables", "sbp-suspension", "sbp-tcb-confirmation", "sbp-overlap"]
      method := "Consulta das Tabelas 9/10 SBP 2021 e regra de suspensão, separadas da AAP 2022."
      population := "RN de 22–45 semanas aceitos no schema, idade até 168 h. Tabela ≥35 semanas começa em 24 h; <35 usa faixas por IG."
      variant := "SBP 2021, Tabelas 9/10; referência ≥35 semanas derivada da AAP 2004, sem misturar AAP 2022."
      calculation := "Na Tabela 9, a linha de 5–7 dias é constante entre 120 e 168 h. Os intervalos entre as demais linhas usam interpolação linear. Para ≥35 semanas, os agravantes da tabela reduzem o limiar de fototerapia em 2 mg/dL. A comparação usa o limiar ajustado em décimos. Para <35, sem agravante usa o extremo superior e com agravante usa o inferior das faixas."
      thresholds := "Suspensão em BST: ≥38 semanas ≤11,5; 35–37 ≤9,5 antes de 120 h; ≥35 semanas ≤14 a partir de 120 h; <35 semanas ≤(limiar de fototerapia−2). Só avalia suspensão durante fototerapia."
      interpretation := "BTc em zona de alerta ou coletada durante tratamento requer confirmação sérica. Quando os critérios numéricos de início e suspensão se sobrepõem durante fototerapia, o módulo orienta reavaliar a tendência sérica, o exame clínico e os agravantes. Sinais clínicos exigem avaliação mesmo abaixo da tabela."
      limitations := "Na Tabela 10, o núcleo soma os dias de gestação ao nascimento e os dias completos de vida. Se a faixa depender de dias de gestação desconhecidos ou a IG corrigida ultrapassar 34+6, a avaliação exige revisão."
      inputs := #[
        { label := "Idade gestacional ao nascer e dias adicionais", unit := "semanas e dias de 0 a 6" },
        { label := "Idade da amostra", unit := "horas de vida" },
        { label := "Bilirrubina total", unit := "mg/dL" },
        { label := "Tipo de amostra", unit := "BST/BTc" },
        { label := "Agravantes específicos da Tabela 9 ou 10", unit := "ausência/presença confirmada" },
        { label := "Fototerapia atual", unit := "Sim/Não confirmado" }
      ]
      sources := #[
        { id := "sbp2021"
          reference := .evidence "reference-2" (some "Sociedade Brasileira de Pediatria. Hiperbilirrubinemia indireta no período neonatal. Manual nº 10, 29/09/2021.") none
          role := "definition"
          supports := #["method", "population", "calculation", "thresholds", "interpretation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabelas 9/10 e suspensão nas páginas 19–20 conferidas no PDF oficial; a nota para <35 semanas menciona idade gestacional corrigida." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Os 24 valores da Tabela 9 e 20 extremos da Tabela 10 foram conferidos no manual. Os critérios de suspensão, fatores agravantes e uso da IG corrigida foram confrontados com o texto das páginas 19–20." } },
    { toolId := some "bhutani"
      claimIds := #["bhutani-population", "bhutani-boundaries", "bhutani-reading"]
      method := "Classificação de BST nas zonas percentílicas horárias do nomograma de Bhutani 1999."
      population := "Referência de RN saudáveis com Coombs direto negativo. O nomograma descreve 35 semanas com peso ≥2.500 g ou ≥36 semanas com peso ≥2.000 g. O MedCalc avalia a primeira BST pré-alta entre 18 e 72 h e exige IG ≥35. Peso ao nascer e confirmação de recém-nascido clinicamente bem, adequado para a idade, sem Coombs positivo conhecido e sem fototerapia prévia à amostra são obrigatórios."
      variant := "Bhutani 1999 histórico, exclusivo para BST 18–72 h; não é protocolo AAP 2022."
      calculation := "Usa leitura da figura original, aproximada a 0,5 mg/dL nos pontos de ancoragem e interpolada entre eles. A interface identifica zonas sem emitir percentis numéricos exatos."
      thresholds := "A até 1 mg/dL de qualquer linha, inclusive nas bordas, a zona é indeterminada. Fora dessa margem, a leitura diferencia as quatro zonas de P40, P75 e P95."
      interpretation := "Zonas estimam risco de hiperbilirrubinemia subsequente e orientam avaliação/seguimento; não indicam fototerapia ou exsanguineotransfusão."
      limitations := "A figura publicada não contém uma tabela horária exata. A margem de 1 mg/dL é uma escolha conservadora do aplicativo e não foi validada na coorte original."
      inputs := #[
        { label := "Idade gestacional", unit := "semanas completas" },
        { label := "Peso ao nascer e elegibilidade para o nomograma", unit := "gramas e confirmação clínica" },
        { label := "Idade da amostra", unit := "horas de vida" },
        { label := "Bilirrubina total", unit := "mg/dL" },
        { label := "Tipo de amostra", unit := "somente BST" }
      ]
      sources := #[
        { id := "bhutani1999"
          reference := .evidence "reference-3" (some "Bhutani VK, Johnson L, Sivieri EM. Predictive ability of a predischarge hour-specific serum bilirubin for subsequent significant hyperbilirubinemia in healthy term and near-term newborns. Pediatrics. 1999;103:6–14. DOI: 10.1542/peds.103.1.6.") (some "https://pubmed.ncbi.nlm.nih.gov/9917432/")
          role := "definition"
          supports := #["method", "population", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "Resumo original conferido para desenho da coorte, amostra pré-alta, exclusões clínicas e uso das zonas percentílicas." },
        { id := "figura-bhutani"
          reference := .evidence "bhutani-figure" (some "Figura 2 original reproduzida com autorização da AAP, Baylor University Medical Center Proceedings 2005, figura 1.") none
          role := "definition"
          supports := #["calculation", "thresholds"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Linhas P40, P75 e P95 confrontadas com os eixos da reprodução." },
        { id := "nice-bhutani"
          reference := .evidence "bhutani-population-review" (some "NICE CG98.1, addendum de 2016, apêndice G, pp. 303–304.") none
          role := "definition"
          supports := #["population", "inputs"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Extração da coorte original: idade gestacional, peso ao nascer e critérios clínicos." }
      ]
      correspondence :=
        { status := "partial"
          summary := "População conferida na publicação e na extração do NICE. As linhas são aproximações gráficas da reprodução autorizada; a zona é indeterminada perto das fronteiras." } }
  ] }

def descriptor : CalculatorDescriptor := {
  id := calculatorId
  name := "Bilirrubina Neonatal"
  category := "neonatal-pediatrics"
  description := "Avaliação AAP, SBP e Bhutani para hiperbilirrubinemia neonatal e curvas de referência."
  clinicalVersion
  references := #[
    "Kemper et al. Pediatrics 2022;150(3):e2022058859, suplementos 1 a 4. https://doi.org/10.1542/peds.2022-058859",
    "Sociedade Brasileira de Pediatria. Hiperbilirrubinemia indireta no período neonatal. 2021, tabelas 9–10. https://www.sbp.com.br/fileadmin/user_upload/23176c-MO_Hiperbilirrubinemia_indireta_periodo_neo.pdf",
    "Bhutani, Johnson e Sivieri. Pediatrics 1999;103(1):6–14. https://doi.org/10.1542/peds.103.1.6",
    "Figura original de Bhutani et al. reproduzida com autorização da AAP. Fig. 1 em Baylor University Medical Center Proceedings 2005;18:217–219. https://pmc.ncbi.nlm.nih.gov/articles/PMC1200728/#F1",
    "NICE CG98.1. Addendum neonatal jaundice, 2016. Apêndice G, extração da coorte de Bhutani. https://www.nice.org.uk/guidance/cg98/evidence/addendum-pdf-2490921037"
  ]
  verification
  inputSchemaJson := inputSchema
  resultSchemaJson := resultSchema
  evaluate
}

end MedCalc.Calculators.NeonatalBilirubin
