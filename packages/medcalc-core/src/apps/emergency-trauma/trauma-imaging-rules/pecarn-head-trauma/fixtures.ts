import type { PecarnInput } from "./schema";

// Kuppermann et al. (2009), inclusion and exclusion criteria (p. 1162) and Figure 3 (p. 1168).
export const baseline: PecarnInput = {
  ageMonths: 23,
  hoursSinceInjury: 2,
  gcs: 15,
  bluntInjury: true,
  penetratingInjury: false,
  trivialInjury: false,
  brainTumor: false,
  neurologicalDisorder: false,
  priorNeuroimaging: false,
  ventricularShunt: false,
  bleedingDisorder: false,
  suspectedAbuse: false,
  mechanism: "other",
  alteredMentalStatus: false,
  palpableSkullFracture: false,
  basilarSkullFractureSigns: false,
  nonFrontalScalpHematoma: false,
  lossOfConsciousness: false,
  notActingNormally: false,
  vomiting: false,
  severeHeadache: false,
};

type Risk = "not-applicable" | "incomplete" | "very-low" | "intermediate" | "high";

export const eligibilityCases = [
  [{ ageMonths: 215 }, "very-low"],
  [{ ageMonths: 216 }, "not-applicable"],
  [{ ageMonths: 217 }, "not-applicable"],
  [{ hoursSinceInjury: 23.9 }, "very-low"],
  [{ hoursSinceInjury: 24 }, "very-low"],
  [{ hoursSinceInjury: 24.1 }, "not-applicable"],
  [{ gcs: 13 }, "not-applicable"],
  [{ gcs: 14, alteredMentalStatus: undefined }, "high"],
  [{ gcs: 15 }, "very-low"],
  [{ penetratingInjury: true }, "not-applicable"],
  [{ bleedingDisorder: true }, "not-applicable"],
  [{ ventricularShunt: true }, "not-applicable"],
  [{ suspectedAbuse: true }, "not-applicable"],
  [{ bluntInjury: undefined, gcs: 14 }, "incomplete"],
] satisfies [Partial<PecarnInput>, Risk][];

export const predictorCases = [
  [{ ageMonths: 23, lossOfConsciousness: true, lossOfConsciousnessSeconds: 4 }, "very-low"],
  [{ ageMonths: 24, lossOfConsciousness: true, lossOfConsciousnessSeconds: 4 }, "intermediate"],
  [{ ageMonths: 25, lossOfConsciousness: true, lossOfConsciousnessSeconds: 4 }, "intermediate"],
  [{ lossOfConsciousness: true, lossOfConsciousnessSeconds: 5 }, "intermediate"],
  [{ lossOfConsciousness: true, lossOfConsciousnessSeconds: 5.01 }, "intermediate"],
  [{ lossOfConsciousness: true }, "incomplete"],
  [{ mechanism: "fall", fallHeightMeters: 0.899 }, "very-low"],
  [{ mechanism: "fall", fallHeightMeters: 0.9 }, "very-low"],
  [{ mechanism: "fall", fallHeightMeters: 0.901 }, "intermediate"],
  [{ ageMonths: 24, mechanism: "fall", fallHeightMeters: 1.499 }, "very-low"],
  [{ ageMonths: 24, mechanism: "fall", fallHeightMeters: 1.5 }, "very-low"],
  [{ ageMonths: 24, mechanism: "fall", fallHeightMeters: 1.501 }, "intermediate"],
  [{ ageMonths: 24, vomiting: true }, "intermediate"],
  [{ ageMonths: 24, basilarSkullFractureSigns: true }, "high"],
  [{ palpableSkullFracture: true, mechanism: undefined }, "high"],
  [{ nonFrontalScalpHematoma: undefined }, "incomplete"],
  [{ alteredMentalStatus: undefined, mechanism: "severe" }, "incomplete"],
] satisfies [Partial<PecarnInput>, Risk][];
