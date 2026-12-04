import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const uceisVascularPatternSchema = Schema.Literals([
  "normal",
  "patchy-obliteration",
  "obliterated",
]);
export const uceisBleedingSchema = Schema.Literals([
  "none",
  "mucosal",
  "luminal-mild",
  "luminal-moderate-severe",
]);
export const uceisErosionsUlcersSchema = Schema.Literals([
  "none",
  "erosions",
  "superficial-ulcer",
  "deep-ulcer",
]);

export const uceisInputSchema = Schema.Struct({
  vascularPattern: uceisVascularPatternSchema,
  bleeding: uceisBleedingSchema,
  erosionsUlcers: uceisErosionsUlcersSchema,
});

export const uceisResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(8)),
  }),
);

export type UceisBleeding = typeof uceisBleedingSchema.Type;
export type UceisErosionsUlcers = typeof uceisErosionsUlcersSchema.Type;
export type UceisInput = typeof uceisInputSchema.Type;
export type UceisResult = typeof uceisResultSchema.Type;
export type UceisVascularPattern = typeof uceisVascularPatternSchema.Type;
