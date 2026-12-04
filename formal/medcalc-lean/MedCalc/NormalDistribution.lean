module

public section

namespace MedCalc.NormalDistribution

/-- Normal CDF, as a percent. This is the original MedCalc approximation (A&S 7.1.26). -/
def normalCdfPercent (z : Float) : Float :=
  let sign : Float := if z < 0 then -1 else 1
  let x := z.abs / (2 : Float).sqrt
  let t := 1 / (1 + 0.3275911 * x)
  let erf := 1 - ((((1.061405429 * t - 1.453152027) * t + 1.421413741) * t - 0.284496736) * t + 0.254829592) *
    t * (-x * x).exp
  50 * (1 + sign * erf)

end MedCalc.NormalDistribution
