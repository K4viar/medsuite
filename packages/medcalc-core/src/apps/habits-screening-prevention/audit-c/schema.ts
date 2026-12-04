import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

const sex = Schema.optional(Schema.Literals(["male", "female"]));
const scoreItem = Schema.Finite.check(Schema.isInt())
  .check(Schema.isGreaterThanOrEqualTo(0))
  .check(Schema.isLessThanOrEqualTo(4));

export const auditCInputSchema = Schema.Union([
  Schema.Struct({
    frequency: Schema.Literal(0),
    quantity: Schema.optional(Schema.Literal(0)),
    heavyDrinking: Schema.optional(Schema.Literal(0)),
    sex,
  }),
  Schema.Struct({
    frequency: scoreItem.check(Schema.isGreaterThanOrEqualTo(1)),
    quantity: scoreItem,
    heavyDrinking: scoreItem,
    sex,
  }),
]);

export type AuditCInput = typeof auditCInputSchema.Type;

export const auditCResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(12)),
    screeningCutoff: Schema.NullOr(Schema.Union([Schema.Literal(3), Schema.Literal(4)])),
    screenPositive: Schema.NullOr(Schema.Boolean),
  }),
);
