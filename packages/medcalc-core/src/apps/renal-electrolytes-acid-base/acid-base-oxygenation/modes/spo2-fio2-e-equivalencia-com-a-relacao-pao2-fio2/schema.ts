import { Schema } from "effect";
import {
  isValidFio2Input,
  simpleCalculatorResultSchema,
} from "../../../../../shared/clinical/index";
import { ardsAltitudeSchema } from "../../ardsAltitude";

export const spo2Fio2InputSchema = ardsAltitudeSchema.mapFields(
  (fields) => ({
    ...fields,
    isAdult: Schema.Boolean,
    spo2Percent: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(50)).check(
      Schema.isLessThanOrEqualTo(97),
    ),
    fio2: Schema.Finite.check(
      Schema.makeFilter((value) =>
        isValidFio2Input(value) ? undefined : "FiO2 deve ser fração 0,21-1 ou porcentagem 21-100.",
      ),
    ),
    isIntubatedWithPeepAtLeast5: Schema.Boolean,
  }),
  { unsafePreserveChecks: true },
);

export const spo2Fio2SeveritySchema = Schema.Literals([
  "above-ards-threshold",
  "mild",
  "moderate",
  "severe",
]);

export const spo2Fio2ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    sfRatio: Schema.Finite,
    unadjustedSfRatio: Schema.optional(Schema.Finite),
    estimatedPao2Fio2Ratio: Schema.NullOr(Schema.Finite),
    fio2Fraction: Schema.Finite,
    correctedFio2Fraction: Schema.Finite,
    globalDefinitionRatio: Schema.optional(Schema.Finite),
    globalDefinitionBand: Schema.optional(spo2Fio2SeveritySchema),
    altitudeCorrected: Schema.Boolean,
    classificationStatus: Schema.Literals(["provisional", "formal", "numeric"]),
    severity: spo2Fio2SeveritySchema,
  }),
);

export type Spo2Fio2Input = typeof spo2Fio2InputSchema.Type;
export type Spo2Fio2Severity = typeof spo2Fio2SeveritySchema.Type;
export type Spo2Fio2Result = typeof spo2Fio2ResultSchema.Type;
