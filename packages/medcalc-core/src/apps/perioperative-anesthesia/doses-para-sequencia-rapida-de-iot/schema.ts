import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const rsiWeightBasisSchema = Schema.Literals(["total-body-weight", "protocol-defined"]);

export const rsiDosingInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  weightKg: Schema.Finite.check(Schema.isGreaterThan(0)),
  weightBasis: rsiWeightBasisSchema,
  medication: Schema.optional(
    Schema.Literals(["all", "etomidate", "ketamine", "propofol", "succinylcholine", "rocuronium"]),
  ),
  rsiSafetyConfirmed: Schema.Literal(true),
});

export const rsiDoseItemSchema = Schema.Struct({
  medication: Schema.String,
  role: Schema.Literals(["Indução", "Bloqueio neuromuscular"]),
  route: Schema.Literal("IV"),
  dosePerKgText: Schema.String,
  doseRangePerKgText: Schema.String,
  doseText: Schema.String,
  doseRangeText: Schema.String,
  caution: Schema.String,
});

export const rsiDosingResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    population: Schema.Literal("adult"),
    route: Schema.Literal("IV"),
    weightBasis: rsiWeightBasisSchema,
    isPrescriptive: Schema.Literal(false),
    doses: Schema.Array(rsiDoseItemSchema),
  }),
);

export type RsiWeightBasis = typeof rsiWeightBasisSchema.Type;
export type RsiDosingInput = typeof rsiDosingInputSchema.Type;
export type RsiDoseItem = typeof rsiDoseItemSchema.Type;
export type RsiDosingResult = typeof rsiDosingResultSchema.Type;
