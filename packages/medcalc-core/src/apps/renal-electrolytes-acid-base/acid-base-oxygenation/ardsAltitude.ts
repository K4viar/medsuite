import { Schema } from "effect";
export const ardsAltitudeSchema = Schema.Struct({
  altitudeMeters: Schema.optional(Schema.Finite),
  barometricPressureMmHg: Schema.optional(
    Schema.Finite.check(Schema.isGreaterThanOrEqualTo(300)).check(Schema.isLessThanOrEqualTo(760)),
  ),
}).check(
  Schema.makeFilter(({ altitudeMeters, barometricPressureMmHg }) =>
    barometricPressureMmHg === undefined || altitudeMeters !== undefined
      ? undefined
      : {
          path: ["altitudeMeters"],
          issue: "informe a altitude do local junto com a pressão barométrica.",
        },
  ),
);
