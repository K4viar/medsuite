import type { SpecializedCalculatorId } from "./registry";
import type { ResultPresenter } from "./results/model";
import { presentTrauma, presentVte } from "./results/decisions";
import {
  presentBilirubin,
  presentBmi,
  presentFetalBiometry,
  presentGestation,
  presentPediatricFluids,
  presentQtc,
  presentRenal,
} from "./results/measurements";
import {
  presentApgar,
  presentBishop,
  presentChadsVasc,
  presentCurb,
  presentGcs,
  presentHasBled,
  presentHeart,
  presentNihss,
  presentPediatricGcs,
  presentPneumonia,
  presentRockall,
  presentSofa,
  presentUpperGi,
} from "./results/scores";

export type { ResultMetric, ResultPresentation, ResultSection } from "./results/model";

const specializedPresenters = {
  "apgar-score": presentApgar,
  "bishop-score": presentBishop,
  "bmi-universal": presentBmi,
  "chads-vasc": presentChadsVasc,
  "curb-65": presentCurb,
  "fetal-biometry": presentFetalBiometry,
  gcs: presentGcs,
  "gest-calc": presentGestation,
  "glasgow-pediatrica": presentPediatricGcs,
  "has-bled": presentHasBled,
  "heart-score": presentHeart,
  "neonatal-bilirubin": presentBilirubin,
  nihss: presentNihss,
  "pediatric-fluids": presentPediatricFluids,
  "pneumonia-disposition": presentPneumonia,
  qtc: presentQtc,
  "renal-drug-dosing": presentRenal,
  "rockall-hda": presentRockall,
  sofa: presentSofa,
  "trauma-imaging-rules": presentTrauma,
  "upper-gi-bleed": presentUpperGi,
  "vte-diagnostic": presentVte,
} satisfies Record<SpecializedCalculatorId, ResultPresenter>;

const presenters = new Map<string, ResultPresenter>(Object.entries(specializedPresenters));

export function hasSpecializedResult(id: string) {
  return presenters.has(id);
}

export function presentInstrumentResult(id: string, value: unknown) {
  return presenters.get(id)?.(value) ?? null;
}
