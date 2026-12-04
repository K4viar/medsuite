import { isBhutaniSampleAge, type NeonatalBilirubinInput, type TherapyChartInput } from "./schema";
import type { BilirubinMeasurement, SharedBilirubinState } from "./types";

type SampleState = Pick<SharedBilirubinState, "latestMeasurement" | "chartBaselineAge">;

export function buildTherapyInputFromSharedState(
  { latestMeasurement, chartBaselineAge }: SampleState,
  chart: TherapyChartInput | null,
  isUnderPhototherapy: boolean | null,
): NeonatalBilirubinInput | null {
  if (!chart || !latestMeasurement || isUnderPhototherapy === null) return null;
  return {
    ...chart,
    ageHours: chartBaselineAge,
    bilirubinTotal: latestMeasurement.value,
    measureType: latestMeasurement.type,
    isUnderPhototherapy,
  };
}

export function firstBhutaniSample<T extends { type: string; ageHours: number }>(
  measurements: readonly T[],
): T | null {
  let first: T | null = null;
  for (const sample of measurements) {
    if (
      sample.type === "bst" &&
      isBhutaniSampleAge(sample.ageHours) &&
      (first === null || sample.ageHours < first.ageHours)
    )
      first = sample;
  }
  return first;
}

export function buildBhutaniInput(
  ga: number | null,
  confirmedSample: BilirubinMeasurement | null,
  birthWeightGrams: number | null,
): NeonatalBilirubinInput | null {
  if (!confirmedSample || ga === null || birthWeightGrams === null) return null;
  return {
    protocol: "bhutani",
    birthWeightGrams,
    cohortConfirmed: true,
    ga,
    ageHours: confirmedSample.ageHours,
    bilirubinTotal: confirmedSample.value,
    measureType: confirmedSample.type,
    risk: "noRisk",
    isUnderPhototherapy: false,
  };
}
