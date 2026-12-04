import type { AgeHours, MgPerDl } from "../../../shared/lib/units";

import type { EpiRiskFactors, NeuroRiskFactors } from "./schema";

export type ProtocolMode = "aap" | "bhutani" | "sbp";
export type MeasureType = "bst" | "btc";

export interface BilirubinMeasurement {
  id: string;
  ageHours: AgeHours;
  value: MgPerDl;
  unit: "mg/dL";
  type: MeasureType;
}

export type UrgencyLevel = "safe" | "caution" | "phototherapy" | "escalation" | "exchange";

export type BhutaniZone = "low" | "lowInter" | "highInter" | "high" | "indeterminate";

type StateUpdater<T> = (value: T | ((previous: T) => T)) => void;

export interface SharedBilirubinState {
  ga: number | null;
  setGa: (v: number | null) => void;
  days: number | string;
  setDays: (v: number | string) => void;
  hours: number | string;
  setHours: (v: number | string) => void;
  birthDateTime: string;
  setBirthDateTime: (v: string) => void;
  measurements: BilirubinMeasurement[];
  setMeasurements: StateUpdater<BilirubinMeasurement[]>;
  measureType: MeasureType;
  setMeasureType: StateUpdater<MeasureType>;
  ageHours: number | null;
  ageError: string | null;
  latestMeasurement: BilirubinMeasurement | null;
  chartBaselineAge: number;
  riskFactors: NeuroRiskFactors;
  setRiskFactors: StateUpdater<NeuroRiskFactors>;
  isNeuroRiskStatusConfirmed: boolean;
  setIsNeuroRiskStatusConfirmed: StateUpdater<boolean>;
  epiFactors: EpiRiskFactors;
  setEpiFactors: StateUpdater<EpiRiskFactors>;
  isEpiRiskStatusConfirmed: boolean;
  setIsEpiRiskStatusConfirmed: StateUpdater<boolean>;
}

export type BilirubinMeasurementList = BilirubinMeasurement[];
export type LatestBilirubinMeasurement = BilirubinMeasurement | null;
