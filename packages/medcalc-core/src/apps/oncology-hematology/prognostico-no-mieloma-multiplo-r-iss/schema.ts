import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const ldhStatusSchema = Schema.Literals(["normal", "elevated"]);
export const issStageSchema = Schema.Literals(["I", "II", "III"]);
export const rIssStageSchema = Schema.Literals(["I", "II", "III"]);

export const rIssInputSchema = Schema.Struct({
  beta2MicroglobulinMgL: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
  albuminGdl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0.1)).check(
    Schema.isLessThanOrEqualTo(10),
  ),
  ldhStatus: ldhStatusSchema,
  hasHighRiskCytogenetics: Schema.Boolean,
});

export const rIssResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    issStage: issStageSchema,
    rIssStage: rIssStageSchema,
  }),
);

export type LdhStatus = typeof ldhStatusSchema.Type;
export type RIssInput = typeof rIssInputSchema.Type;
export type RIssResult = typeof rIssResultSchema.Type;
export type RIssStage = typeof rIssStageSchema.Type;
