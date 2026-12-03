import { Schema } from "effect";
import { NonNegativeNumber } from "../primitives/clinical-units";
import { ProtocolId } from "../primitives/ids";
import { NonEmptyString, UuidString } from "../schema";

export const MedicationDose = Schema.Struct({
  value: Schema.Finite.check(Schema.isGreaterThan(0)),
  unit: Schema.Literals(["mg", "mcg", "g", "mL", "UI", "mg/kg"]),
});
export type MedicationDose = Schema.Schema.Type<typeof MedicationDose>;

const renalBounds = {
  minInclusive: NonNegativeNumber,
  maximum: Schema.optional(Schema.Finite.check(Schema.isGreaterThan(0))),
  includesMaximum: Schema.optional(Schema.Literal(true)),
  instruction: NonEmptyString,
};
export const RenalAdjustmentRule = Schema.Union([
  Schema.Struct({
    ...renalBounds,
    metric: Schema.Literal("indexedEgfr"),
    unit: Schema.Literal("mL/min/1.73m2"),
  }),
  Schema.Struct({
    ...renalBounds,
    metric: Schema.Literals(["creatinineClearance", "absoluteGfr"]),
    unit: Schema.Literal("mL/min"),
  }),
]).check(
  Schema.makeFilter(({ minInclusive, maximum }) => maximum === undefined || minInclusive < maximum),
);
export type RenalAdjustmentRule = Schema.Schema.Type<typeof RenalAdjustmentRule>;

export const WeightBasedDosing = Schema.Struct({
  value: Schema.Finite.check(Schema.isGreaterThan(0)),
  unit: Schema.Literals(["mg/kg/dose", "mg/kg/day"]),
  concentrationMgMl: Schema.Finite.check(Schema.isGreaterThan(0)),
  maximumMgPerDose: Schema.Finite.check(Schema.isGreaterThan(0)),
  maximumMgPerDay: Schema.Finite.check(Schema.isGreaterThan(0)),
});

export const RegimenDrug = Schema.Struct({
  dcb: NonEmptyString,
  renameSus: Schema.Boolean,
  dose: MedicationDose,
  route: NonEmptyString,
  frequency: NonEmptyString,
  duration: NonEmptyString,
  renalAdjustments: Schema.Array(RenalAdjustmentRule),
  presentation: Schema.optional(NonEmptyString),
  dilutionOrAdministration: Schema.optional(NonEmptyString),
  infusionRate: Schema.optional(NonEmptyString),
  weightBasedDosing: Schema.optional(WeightBasedDosing),
});
export type RegimenDrug = Schema.Schema.Type<typeof RegimenDrug>;

export const RxProtocolKind = Schema.Literals([
  "outpatient_prescription",
  "emergency_order",
  "blood_product",
  "clinical_reference",
]);

export const RxCareSetting = Schema.Literals([
  "outpatient",
  "emergency",
  "pediatrics",
  "palliative",
  "both",
]);

const sourcePage = Schema.Struct({
  page: Schema.Int.check(Schema.isGreaterThan(0)),
  label: NonEmptyString,
  origin: NonEmptyString,
});

const auditItem = Schema.Struct({
  id: NonEmptyString,
  name: NonEmptyString,
  result: NonEmptyString,
  humanApproved: Schema.Boolean,
  priority: Schema.String,
  open: Schema.Boolean,
  p0Open: Schema.Boolean,
  guideLocation: Schema.String,
  evidenceLocation: Schema.String,
  scope: Schema.String,
  sourceIds: Schema.Array(NonEmptyString),
  sourceReferences: Schema.Array(
    Schema.Struct({
      code: NonEmptyString,
      title: NonEmptyString,
      url: Schema.String,
      version: Schema.String,
      limitations: Schema.String,
    }),
  ),
  decision: Schema.String,
});

const entry = Schema.Struct({
  id: NonEmptyString,
  title: NonEmptyString,
  text: Schema.String,
  sourcePages: Schema.Array(sourcePage),
  auditIds: Schema.optional(Schema.Array(NonEmptyString)),
  quarantine: Schema.optional(Schema.Struct({ code: NonEmptyString, reason: NonEmptyString })),
});

const medicationMention = Schema.Struct({
  sourceId: NonEmptyString,
  dcb: NonEmptyString,
  drugClass: Schema.optional(NonEmptyString),
});

export const RxProtocol = Schema.Struct({
  protocolId: ProtocolId,
  name: NonEmptyString,
  version: NonEmptyString,
  protocolKind: RxProtocolKind,
  careSetting: RxCareSetting,
  specialties: Schema.NonEmptyArray(NonEmptyString),
  keywords: Schema.Array(NonEmptyString),
  indications: NonEmptyString,
  auditStatus: Schema.Literals(["legacy_review", "draft", "partial"]),
  issuanceEligible: Schema.Boolean,
  drugs: Schema.Array(RegimenDrug),
  references: Schema.Array(NonEmptyString),
  pediatricContent: Schema.optional(Schema.Boolean),
  sourcePages: Schema.optional(Schema.Array(sourcePage)),
  nonPharmacologicGuidance: Schema.optional(Schema.Array(NonEmptyString)),
  redFlags: Schema.optional(Schema.Array(NonEmptyString)),
  sourceIds: Schema.optional(Schema.Array(NonEmptyString)),
  medicationMentions: Schema.optional(Schema.Array(medicationMention)),
  consultationEntries: Schema.optional(Schema.Array(entry)),
  auditItems: Schema.optional(Schema.Array(auditItem)),
}).check(
  Schema.makeFilter(
    (protocol) =>
      !protocol.issuanceEligible ||
      (protocol.protocolKind === "outpatient_prescription" &&
        protocol.auditStatus === "legacy_review" &&
        protocol.drugs.length > 0),
  ),
);
export type RxProtocol = Schema.Schema.Type<typeof RxProtocol>;
export const RxCatalogOutput = Schema.Struct({ protocols: Schema.Array(RxProtocol) });

const positive = Schema.Finite.check(Schema.isGreaterThan(0));
const pediatricInputs = {
  ageMonths: NonNegativeNumber,
  minimumAgeMonths: NonNegativeNumber,
  weightKg: positive,
  indication: NonEmptyString,
  sourceDocument: NonEmptyString,
  sourceLocation: NonEmptyString,
  sourceUrl: NonEmptyString,
};
export const PediatricCheckInput = Schema.Union([
  Schema.Struct({
    ...pediatricInputs,
    kind: Schema.Literal("medication"),
    medicine: NonEmptyString,
    rule: Schema.Literals(["per_dose", "per_day"]),
    mgKg: positive,
    administrationsPerDay: Schema.Int.check(Schema.isGreaterThan(0)),
    maximumMgPerDose: positive,
    maximumMgPerDay: positive,
    strengthMg: positive,
    strengthMl: positive,
    dropsPerMl: Schema.optional(positive),
  }),
  Schema.Struct({
    ...pediatricInputs,
    kind: Schema.Literal("volume"),
    mlKg: positive,
    maximumMl: positive,
  }),
]);
export type PediatricCheckInput = Schema.Schema.Type<typeof PediatricCheckInput>;

export const PediatricCheckResult = Schema.Union([
  Schema.Struct({ kind: Schema.Literal("blocked"), message: NonEmptyString }),
  Schema.Struct({
    kind: Schema.Literal("medication"),
    mgPerDose: positive,
    mgPerDay: positive,
    mlPerDose: positive,
    concentrationMgMl: positive,
    dropsPerDose: Schema.optional(positive),
  }),
  Schema.Struct({ kind: Schema.Literal("volume"), ml: positive }),
]);
export type PediatricCheckResult = Schema.Schema.Type<typeof PediatricCheckResult>;

export const PediatricWeightInput = Schema.Struct({
  patientId: UuidString,
  consultationId: Schema.optional(UuidString),
});
export const PediatricWeightOutput = Schema.Struct({
  weightKg: Schema.NullOr(positive),
  measuredAt: Schema.NullOr(NonEmptyString),
});
