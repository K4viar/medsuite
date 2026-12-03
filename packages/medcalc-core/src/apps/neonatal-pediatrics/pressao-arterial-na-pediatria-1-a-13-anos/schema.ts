import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

const measuredBloodPressureSchema = Schema.Struct({
  systolicMmHg: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(40))
    .check(Schema.isLessThanOrEqualTo(260)),
  diastolicMmHg: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(20))
    .check(Schema.isLessThanOrEqualTo(180)),
});

const percentileThresholdSchema = Schema.Struct({
  systolicP90MmHg: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(40))
    .check(Schema.isLessThanOrEqualTo(220)),
  systolicP95MmHg: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(40))
    .check(Schema.isLessThanOrEqualTo(240)),
  diastolicP90MmHg: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(20))
    .check(Schema.isLessThanOrEqualTo(160)),
  diastolicP95MmHg: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(20))
    .check(Schema.isLessThanOrEqualTo(170)),
});

const childBloodPressureInputSchema = measuredBloodPressureSchema
  .pipe(
    Schema.fieldsAssign({
      ageYears: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(1))
        .check(Schema.isLessThanOrEqualTo(12)),
    }),
  )
  .pipe(Schema.fieldsAssign(percentileThresholdSchema.fields));

const adolescentBloodPressureInputSchema = measuredBloodPressureSchema.pipe(
  Schema.fieldsAssign({
    ageYears: Schema.Literal(13),
  }),
);

export const pediatricBloodPressureInputSchema = Schema.Union([
  childBloodPressureInputSchema,
  adolescentBloodPressureInputSchema,
]);

export const pediatricBloodPressureCategorySchema = Schema.Literals([
  "normal",
  "elevated",
  "stage-1",
  "stage-2",
]);

export const pediatricBloodPressureResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    category: pediatricBloodPressureCategorySchema,
    systolicCategory: pediatricBloodPressureCategorySchema,
    diastolicCategory: pediatricBloodPressureCategorySchema,
    usesAdolescentThresholds: Schema.Boolean,
  }),
);

export type PediatricBloodPressureInput = typeof pediatricBloodPressureInputSchema.Type;
export type PediatricBloodPressureCategory = typeof pediatricBloodPressureCategorySchema.Type;
export type PediatricBloodPressureResult = typeof pediatricBloodPressureResultSchema.Type;
