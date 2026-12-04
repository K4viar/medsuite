import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const sampsonInputSchema = Schema.Struct({
  totalCholesterolMgDl: Schema.Finite.check(Schema.isGreaterThan(0)),
  hdlMgDl: Schema.Finite.check(Schema.isGreaterThan(0)),
  triglyceridesMgDl: Schema.Finite.check(Schema.isGreaterThan(0)),
}).check(
  Schema.makeFilter(({ totalCholesterolMgDl, hdlMgDl }) =>
    totalCholesterolMgDl > hdlMgDl
      ? undefined
      : { path: ["totalCholesterolMgDl"], issue: "O colesterol total deve ser maior que o HDL-C." },
  ),
);

export type SampsonInput = typeof sampsonInputSchema.Type;

export const sampsonResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    ldlMgDl: Schema.NullOr(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
    nonHdlMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
    validByTriglycerides: Schema.Boolean,
  }),
);
