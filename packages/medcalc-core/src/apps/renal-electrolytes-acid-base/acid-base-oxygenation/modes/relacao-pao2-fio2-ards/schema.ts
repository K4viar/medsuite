import { Schema } from "effect";
import {
  isValidFio2Input,
  simpleCalculatorResultSchema,
} from "../../../../../shared/clinical/index";
import { ardsAltitudeSchema } from "../../ardsAltitude";

export const pao2Fio2InputSchema = ardsAltitudeSchema.mapFields(
  (fields) => ({
    ...fields,
    isAdult: Schema.Boolean,
    pao2MmHg: Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(800)),
    fio2: Schema.Finite.check(
      Schema.makeFilter((value) =>
        isValidFio2Input(value) ? undefined : "FiO2 deve ser fração 0,21-1 ou porcentagem 21-100.",
      ),
    ),
    isIntubatedWithPeepAtLeast5: Schema.Boolean,
  }),
  { unsafePreserveChecks: true },
);

export const pao2Fio2SeveritySchema = Schema.Literals([
  "above-ards-threshold",
  "mild",
  "moderate",
  "severe",
]);

export const pao2Fio2ResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    ratio: Schema.Finite,
    unadjustedRatio: Schema.optional(Schema.Finite),
    fio2Fraction: Schema.Finite,
    correctedFio2Fraction: Schema.Finite,
    globalDefinitionRatio: Schema.optional(Schema.Finite),
    globalDefinitionBand: Schema.optional(pao2Fio2SeveritySchema),
    altitudeCorrected: Schema.Boolean,
    classificationStatus: Schema.Literals(["provisional", "formal", "numeric"]),
    severity: pao2Fio2SeveritySchema,
  }),
);

export type Pao2Fio2Input = typeof pao2Fio2InputSchema.Type;
export type Pao2Fio2Severity = typeof pao2Fio2SeveritySchema.Type;
export type Pao2Fio2Result = typeof pao2Fio2ResultSchema.Type;
