import type { BmiUniversalInput, BmiUniversalResult } from "./schema";

export type Sex = BmiUniversalInput["sex"];
export type Population = BmiUniversalInput["population"];
export type MeasurementType = BmiUniversalInput["chartType"];
export type NutritionalStatus = NonNullable<BmiUniversalResult["classification"]>["status"];
