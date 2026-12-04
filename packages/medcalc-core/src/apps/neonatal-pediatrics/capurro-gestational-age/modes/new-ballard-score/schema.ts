import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../../shared/clinical/index";

export const neuromuscularNames = [
  "posture",
  "squareWindow",
  "armRecoil",
  "poplitealAngle",
  "scarfSign",
  "heelToEar",
] as const;

export const physicalNames = [
  "skin",
  "lanugo",
  "plantarSurface",
  "breast",
  "eyeEar",
  "genitals",
] as const;

const integer = Schema.Finite.check(Schema.isInt());

export const newBallardInputSchema = Schema.Struct({
  postnatalHours: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  posture: integer,
  squareWindow: integer,
  armRecoil: integer,
  poplitealAngle: integer,
  scarfSign: integer,
  heelToEar: integer,
  skin: integer,
  lanugo: integer,
  plantarSurface: integer,
  breast: integer,
  eyeEar: integer,
  genitals: integer,
});

export type NewBallardInput = typeof newBallardInputSchema.Type;

export const newBallardResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    score: integer,
    neuromuscularScore: integer,
    physicalScore: integer,
    gestationalAgeWeeks: Schema.NullOr(integer),
  }),
);
