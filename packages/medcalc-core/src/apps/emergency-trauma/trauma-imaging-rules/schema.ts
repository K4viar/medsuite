import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../shared/clinical/index";

export const traumaRuleModeSchema = Schema.Literals([
  "canadian-ct-head",
  "canadian-c-spine",
  "nexus-c-spine",
  "ottawa-ankle",
  "ottawa-knee",
]);

export const canadianCtHeadInputSchema = Schema.Struct({
  mode: Schema.Literal("canadian-ct-head"),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(130)),
  gcsAtPresentation: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(3))
    .check(Schema.isLessThanOrEqualTo(15)),
  minorHeadInjuryWithin24Hours: Schema.Boolean,
  traumaIsPrimaryEvent: Schema.Boolean,
  witnessedLocAmnesiaOrDisorientation: Schema.Boolean,
  gcsLessThan15At2Hours: Schema.Boolean,
  suspectedOpenOrDepressedSkullFracture: Schema.Boolean,
  basalSkullSigns: Schema.Boolean,
  vomitingEpisodes: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(50)),
  retrogradeAmnesiaMinutes: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(10080)),
  dangerousMechanism: Schema.Boolean,
  anticoagulantOrRelevantAntiplatelet: Schema.Boolean,
  knownCoagulopathy: Schema.Boolean,
  postTraumaticSeizure: Schema.Boolean,
  penetratingSkullInjury: Schema.Boolean,
  acuteFocalNeurologicDeficit: Schema.Boolean,
  unstableVitalSignsOrMajorTrauma: Schema.Boolean,
  returningForReassessment: Schema.Boolean,
  pregnant: Schema.Boolean,
});

export const canadianCSpineInputSchema = Schema.Struct({
  mode: Schema.Literal("canadian-c-spine"),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(130)),
  bluntCervicalTrauma: Schema.Boolean,
  gcs15: Schema.Boolean,
  stableVitalSigns: Schema.Boolean,
  injuryWithin48Hours: Schema.Boolean,
  neckPain: Schema.Boolean,
  visibleInjuryAboveClavicles: Schema.Boolean,
  dangerousMechanism: Schema.Boolean,
  paresthesiasInExtremities: Schema.Boolean,
  simpleRearEndMvc: Schema.Boolean,
  sittingInEd: Schema.Boolean,
  ambulatoryAnyTime: Schema.Boolean,
  delayedNeckPain: Schema.Boolean,
  midlineTenderness: Schema.Boolean,
  canRotate45LeftAndRight: Schema.Boolean,
  acuteParalysis: Schema.Boolean,
  knownVertebralDiseaseOrPreviousSurgery: Schema.Boolean,
  penetratingNeckTrauma: Schema.Boolean,
  returningForReassessment: Schema.Boolean,
  pregnant: Schema.Boolean,
});

export const nexusCSpineInputSchema = Schema.Struct({
  mode: Schema.Literal("nexus-c-spine"),
  bluntCervicalTrauma: Schema.Boolean,
  penetratingTrauma: Schema.Boolean,
  midlineTenderness: Schema.Boolean,
  focalNeurologicDeficit: Schema.Boolean,
  alteredAlertness: Schema.Boolean,
  intoxication: Schema.Boolean,
  painfulDistractingInjury: Schema.Boolean,
});

export const ottawaAnkleInputSchema = Schema.Struct({
  mode: Schema.Literal("ottawa-ankle"),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(130)),
  injuryAgeDays: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(3650),
  ),
  acuteAnkleOrMidfootTrauma: Schema.Boolean,
  malleolarZonePain: Schema.Boolean,
  midfootZonePain: Schema.Boolean,
  lateralMalleolusTenderness: Schema.Boolean,
  medialMalleolusTenderness: Schema.Boolean,
  navicularTenderness: Schema.Boolean,
  fifthMetatarsalTenderness: Schema.Boolean,
  unableFourStepsImmediately: Schema.Boolean,
  unableFourStepsInEd: Schema.Boolean,
  returningForReassessment: Schema.Boolean,
  priorImagingForThisInjury: Schema.Boolean,
  multipleTrauma: Schema.Boolean,
  obviousDeformity: Schema.Boolean,
  alteredLevelOfConsciousness: Schema.Boolean,
  unreliableExamOrUnableToCommunicate: Schema.Boolean,
  neurovascularOrPeripheralNerveDeficit: Schema.Boolean,
  pregnant: Schema.Boolean,
  isolatedSkinInjury: Schema.Boolean,
});

export const ottawaKneeInputSchema = Schema.Struct({
  mode: Schema.Literal("ottawa-knee"),
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(130)),
  injuryAgeDays: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(3650),
  ),
  acuteKneeInjury: Schema.Boolean,
  isolatedPatellarTenderness: Schema.Boolean,
  fibularHeadTenderness: Schema.Boolean,
  unableFlex90: Schema.Boolean,
  unableFourStepsImmediately: Schema.Boolean,
  unableFourStepsInEd: Schema.Boolean,
  returningForReassessment: Schema.Boolean,
  referredWithRadiographs: Schema.Boolean,
  otherFracture: Schema.Boolean,
  isolatedSkinInjury: Schema.Boolean,
  multipleTrauma: Schema.Boolean,
  pregnant: Schema.Boolean,
  paraplegia: Schema.Boolean,
  alteredLevelOfConsciousness: Schema.Boolean,
});

export const traumaImagingRulesInputSchema = Schema.Union([
  canadianCtHeadInputSchema,
  canadianCSpineInputSchema,
  nexusCSpineInputSchema,
  ottawaAnkleInputSchema,
  ottawaKneeInputSchema,
]).annotate({ formDiscriminator: "mode" });

export type TraumaImagingRulesInput = typeof traumaImagingRulesInputSchema.Type;
export type CanadianCtHeadInput = typeof canadianCtHeadInputSchema.Type;
export type CanadianCSpineInput = typeof canadianCSpineInputSchema.Type;
export type NexusCSpineInput = typeof nexusCSpineInputSchema.Type;
export type OttawaAnkleInput = typeof ottawaAnkleInputSchema.Type;
export type OttawaKneeInput = typeof ottawaKneeInputSchema.Type;

const traumaResultFields = {
  mode: traumaRuleModeSchema,
  summary: Schema.String,
  triggeredCriteria: Schema.Array(Schema.String),
  inapplicabilityReasons: Schema.Array(Schema.String),
  limitations: Schema.Array(Schema.String),
  interpretation: clinicalInterpretationSchema,
};

export const traumaImagingRulesResultSchema = Schema.Union([
  Schema.Struct({
    ...traumaResultFields,
    recommendation: Schema.Literal("image"),
    isApplicable: Schema.Literal(true),
  }),
  Schema.Struct({
    ...traumaResultFields,
    recommendation: Schema.Literal("no-image"),
    isApplicable: Schema.Literal(true),
  }),
  Schema.Struct({
    ...traumaResultFields,
    recommendation: Schema.Literal("not-applicable"),
    isApplicable: Schema.Literal(false),
  }),
]);

export type TraumaImagingRulesResult = typeof traumaImagingRulesResultSchema.Type;
