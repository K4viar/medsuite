import { Struct, Schema } from "effect";

export const networkModeSchema = Schema.Literals(["localhost", "lan", "tailscale", "custom"]);

const databaseStatusSchema = Schema.Struct({
  encrypted: Schema.Literal(true),
  path: Schema.String,
  driver: Schema.String,
  sqliteHeaderIsPlaintext: Schema.Boolean,
}).mapFields(Struct.map(Schema.mutableKey));

const networkStatusSchema = Schema.Struct({
  host: Schema.String,
  port: Schema.Finite.check(Schema.isInt(), Schema.isGreaterThan(0)),
  mode: networkModeSchema,
  origin: Schema.String,
}).mapFields(Struct.map(Schema.mutableKey));

export const settingsStatusSchema = Schema.Struct({
  database: databaseStatusSchema,
  network: networkStatusSchema,
  websocketPath: Schema.Literal("/ws"),
}).mapFields(Struct.map(Schema.mutableKey));

export const updateSettingsInputSchema = Schema.Struct({
  clinicName: Schema.optional(Schema.String.check(Schema.isMinLength(1), Schema.isMaxLength(200))),
  physicianName: Schema.optional(Schema.String.check(Schema.isMaxLength(200))),
  crmUf: Schema.optional(Schema.String.check(Schema.isMaxLength(80))),
  clinicAddress: Schema.optional(Schema.String.check(Schema.isMaxLength(300))),
  clinicPhone: Schema.optional(Schema.String.check(Schema.isMaxLength(80))),
  documentFooter: Schema.optional(Schema.String.check(Schema.isMaxLength(1000))),
}).mapFields(Struct.map(Schema.mutableKey));

export const appSettingsSchema = Schema.Struct({
  clinicName: Schema.String,
  physicianName: Schema.String,
  crmUf: Schema.String,
  clinicAddress: Schema.String,
  clinicPhone: Schema.String,
  documentFooter: Schema.String,
}).mapFields(Struct.map(Schema.mutableKey));

export type NetworkMode = Schema.Schema.Type<typeof networkModeSchema>;
export type AppSettings = Schema.Schema.Type<typeof appSettingsSchema>;
