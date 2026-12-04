module

public import MedCalc.Math

public section

namespace MedCalc.AnionGap

open MedCalc.Json MedCalc.Math

def uncorrected (sodium chloride bicarbonate : JsonNum) : ExactRat :=
  (ExactRat.ofJsonNum sodium).sub ((ExactRat.ofJsonNum chloride).add (.ofJsonNum bicarbonate))

def corrected (gap : ExactRat) (albumin : JsonNum) : ExactRat :=
  let difference := (ExactRat.ofNat 4).sub (.ofJsonNum albumin)
  gap.add ((difference.mul (.ofNat 5)).divPosNat 2 (by decide))

end MedCalc.AnionGap
