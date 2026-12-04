import { UuidString } from "./schema";
import { Schema } from "effect";
import { NativeActorSchema, NativeRevisionSchema } from "./native-patient";
import { pairingTokenSchema } from "./pairing-token";
export const NativePairingTokenSchema = pairingTokenSchema;
export const NativePairingEventTypeSchema = Schema.Literals([
  "PairingTokenCreated.v1",
  "PairingTokenConsumed.v1",
  "PairingTokenRevoked.v1",
  "PairingTokenExpired.v1",
  "PairingTokenInvalidated.v1",
]);
export type NativePairingEventType = Schema.Schema.Type<typeof NativePairingEventTypeSchema>;
export const NativePairingEventSchema = Schema.Struct({
  type: NativePairingEventTypeSchema,
  actor: Schema.NullOr(NativeActorSchema),
  data: Schema.Struct({
    token: NativePairingTokenSchema,
    tokenHash: Schema.optionalKey(Schema.String.check(Schema.isPattern(/^[a-f0-9]{64}$/u))),
    expired: Schema.Boolean,
  }),
});
export const NativePairingStateSchema = Schema.Struct({
  ...NativePairingEventSchema.fields.data.fields,
  streamId: UuidString,
  scopeId: UuidString,
  revision: NativeRevisionSchema,
});
export type NativePairingState = Schema.Schema.Type<typeof NativePairingStateSchema>;
