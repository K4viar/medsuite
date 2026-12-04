import { Schema } from "effect";
import { pinCodeSchema, userSessionSchema } from "./auth";

export const NativeInitialAdminInputSchema = Schema.Struct({
  name: Schema.Trim.check(Schema.isMinLength(2), Schema.isMaxLength(120)),
  email: Schema.optional(
    Schema.String.check(
      Schema.isMaxLength(254),
      Schema.makeFilter((value) => value === "" || /^[^\s@]+@[^\s@]+\.[^\s@]+$/u.test(value)),
    ),
  ),
  crm: Schema.optional(Schema.NullOr(Schema.Trim.check(Schema.isMaxLength(120)))),
  specialty: Schema.optional(Schema.NullOr(Schema.Trim.check(Schema.isMaxLength(120)))),
  password: Schema.String.check(Schema.isMinLength(8), Schema.isMaxLength(128)),
  pin: Schema.optional(pinCodeSchema),
});
export type NativeInitialAdminInput = Schema.Schema.Type<typeof NativeInitialAdminInputSchema>;

export const NativeUserSessionSchema = userSessionSchema;
export type NativeUserSession = Schema.Schema.Type<typeof NativeUserSessionSchema>;

export const NativeSessionStatusSchema = Schema.Union([
  Schema.Struct({ authenticated: Schema.Literal(false), user: Schema.Null }),
  Schema.Struct({ authenticated: Schema.Literal(true), user: NativeUserSessionSchema }),
]);

export const NativeOkSchema = Schema.Struct({ ok: Schema.Literal(true) });
export const NativeSetupStatusSchema = Schema.Struct({ needsSetup: Schema.Boolean });
export const NativeServerReadySchema = Schema.Struct({
  type: Schema.Literal("native-server.ready"),
  origin: Schema.String.check(
    Schema.makeFilter((value) => {
      try {
        const url = new URL(value);
        return (
          (url.protocol === "http:" || url.protocol === "https:") &&
          !url.username &&
          !url.password &&
          url.origin === value
        );
      } catch {
        return false;
      }
    }),
  ),
  port: Schema.optional(
    Schema.Int.check(Schema.isGreaterThan(0), Schema.isLessThanOrEqualTo(65535)),
  ),
  scope: Schema.Literal("native-clinical"),
});

export type NativeSessionStatus = Schema.Schema.Type<typeof NativeSessionStatusSchema>;
