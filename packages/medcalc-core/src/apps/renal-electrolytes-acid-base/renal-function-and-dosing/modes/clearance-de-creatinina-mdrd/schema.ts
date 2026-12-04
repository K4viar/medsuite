import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const mdrdInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(120)),
  serumCreatinineMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(20),
  ),
  sex: Schema.Literals(["female", "male"]),
  isPregnant: Schema.Boolean,
  hasUnstableCreatinine: Schema.Boolean,
  isHistoricalReportComparison: Schema.Boolean,
});

export const mdrdResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    egfrMlMin173m2: Schema.Finite.check(Schema.isGreaterThan(0)),
  }),
);

export type MdrdInput = typeof mdrdInputSchema.Type;
export type MdrdResult = typeof mdrdResultSchema.Type;
