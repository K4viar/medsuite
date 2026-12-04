import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const fisherGradeSchema = Schema.Literals(["1", "2", "3", "4"]);

export const classicFisherSchema = Schema.Struct({
  mode: Schema.optional(Schema.Literal("classic")),
  grade: fisherGradeSchema,
});
export const modifiedFisherSchema = Schema.Struct({
  mode: Schema.Literal("modified"),
  bloodPattern: Schema.Literals(["absent", "thin", "thick"]),
  ivh: Schema.Literals(["absent", "present"]),
});
export const fisherInputSchema = Schema.Union([classicFisherSchema, modifiedFisherSchema]);

export const fisherResultSchema = Schema.Union([
  simpleCalculatorResultSchema.pipe(
    Schema.fieldsAssign({
      mode: Schema.optional(Schema.Undefined),
      grade: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(1))
        .check(Schema.isLessThanOrEqualTo(4)),
    }),
  ),
  simpleCalculatorResultSchema.pipe(
    Schema.fieldsAssign({
      mode: Schema.Literal("modified"),
      grade: Schema.Finite.check(Schema.isInt())
        .check(Schema.isGreaterThanOrEqualTo(0))
        .check(Schema.isLessThanOrEqualTo(4)),
    }),
  ),
]);

export type FisherGrade = typeof fisherGradeSchema.Type;
export type FisherInput = typeof fisherInputSchema.Type;
export type FisherResult = typeof fisherResultSchema.Type;
