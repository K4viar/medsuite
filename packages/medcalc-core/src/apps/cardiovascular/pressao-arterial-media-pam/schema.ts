import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const meanArterialPressureInputSchema = Schema.Struct({
  systolicBpMmHg: Schema.Finite.check(Schema.isGreaterThan(0)).check(
    Schema.isLessThanOrEqualTo(400),
  ),
  diastolicBpMmHg: Schema.Finite.check(Schema.isGreaterThan(0)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
}).check(
  Schema.makeFilter((input) =>
    input.systolicBpMmHg > input.diastolicBpMmHg
      ? undefined
      : { path: ["systolicBpMmHg"], issue: "Sistólica deve ser maior que diastólica." },
  ),
);

export const meanArterialPressureResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    mapMmHg: Schema.Finite,
    mapBeforeDisplayRoundingMmHg: Schema.Finite,
    isBelowContextual65MmHg: Schema.Boolean,
    pulsePressureMmHg: Schema.Finite,
  }),
);

export type MeanArterialPressureInput = typeof meanArterialPressureInputSchema.Type;
export type MeanArterialPressureResult = typeof meanArterialPressureResultSchema.Type;
