import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const childPughAscitesSchema = Schema.Literals(["none", "mild", "moderate-severe"]);
export const childPughEncephalopathySchema = Schema.Literals(["none", "grade-1-2", "grade-3-4"]);
export const childPughClassSchema = Schema.Literals(["A", "B", "C"]);

export const childPughInputSchema = Schema.Struct({
  bilirubinMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(80),
  ),
  albuminGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(8),
  ),
  inr: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.5)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  ascites: childPughAscitesSchema,
  encephalopathy: childPughEncephalopathySchema,
});

export const childPughResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(5))
      .check(Schema.isLessThanOrEqualTo(15)),
    childPughClass: childPughClassSchema,
  }),
);

export type ChildPughAscites = typeof childPughAscitesSchema.Type;
export type ChildPughClass = typeof childPughClassSchema.Type;
export type ChildPughEncephalopathy = typeof childPughEncephalopathySchema.Type;
export type ChildPughInput = typeof childPughInputSchema.Type;
export type ChildPughResult = typeof childPughResultSchema.Type;
