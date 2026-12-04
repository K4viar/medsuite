import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const soreThroatModeSchema = Schema.Literals(["centor", "mcisaac", "feverpain"]);
export type SoreThroatMode = typeof soreThroatModeSchema.Type;

const ageShape = {
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(3))
    .check(Schema.isLessThanOrEqualTo(130)),
};
const sharedCentorMcisaacShape = {
  ...ageShape,
  tenderAnteriorCervicalNodes: Schema.Boolean,
  coughAbsent: Schema.Boolean,
};

export const soreThroatInputSchema = Schema.Union([
  Schema.Struct({
    ...sharedCentorMcisaacShape,
    mode: Schema.Literal("centor"),
    historyOfTemperatureGt38: Schema.Boolean,
    tonsillarExudate: Schema.Boolean,
  }),
  Schema.Struct({
    ...sharedCentorMcisaacShape,
    mode: Schema.Literal("mcisaac"),
    reportedOrMeasuredTemperatureGt38: Schema.Boolean,
    tonsillarExudateOrSwelling: Schema.Boolean,
  }),
  Schema.Struct({
    ...ageShape,
    mode: Schema.Literal("feverpain"),
    feverLast24Hours: Schema.Boolean,
    purulence: Schema.Boolean,
    attendsRapidlyWithin3Days: Schema.Boolean,
    severelyInflamedTonsils: Schema.Boolean,
    noCoughOrCoryza: Schema.Boolean,
  }),
]).annotate({ formDiscriminator: "mode" });
export type SoreThroatInput = typeof soreThroatInputSchema.Type;

export const soreThroatRawResultSchema = Schema.Union([
  Schema.Struct({
    mode: Schema.Literal("centor"),
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(4)),
  }),
  Schema.Struct({
    mode: Schema.Literal("mcisaac"),
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(-1))
      .check(Schema.isLessThanOrEqualTo(5)),
    ageAdjustment: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(-1))
      .check(Schema.isLessThanOrEqualTo(1)),
  }),
  Schema.Struct({
    mode: Schema.Literal("feverpain"),
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(5)),
  }),
]);
export type SoreThroatRawResult = typeof soreThroatRawResultSchema.Type;

const soreThroatResultFields = {
  ...simpleCalculatorResultSchema.fields,
  band: Schema.Literals(["low", "intermediate", "high"]),
};

export const soreThroatResultSchema = soreThroatRawResultSchema.mapMembers(
  ([centor, mcisaac, feverpain]) => [
    Schema.Struct({ ...soreThroatResultFields, ...centor.fields }),
    Schema.Struct({ ...soreThroatResultFields, ...mcisaac.fields }),
    Schema.Struct({ ...soreThroatResultFields, ...feverpain.fields }),
  ],
);
export type SoreThroatResult = typeof soreThroatResultSchema.Type;
