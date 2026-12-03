import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../shared/clinical/index";

const untestableNumberSchema = (values: [number, ...number[]]) =>
  Schema.Union([Schema.Literal("UNTESTABLE"), Schema.Literals(values)]);

export const NIHSS_SCORE_ITEM_IDS = [
  "item1a",
  "item1b",
  "item1c",
  "item2",
  "item3",
  "item4",
  "item5a",
  "item5b",
  "item6a",
  "item6b",
  "item7",
  "item8",
  "item9",
  "item10",
  "item11",
] as const;

const nihssScoreSchema = Schema.Struct({
  item1a: Schema.Union([
    Schema.Literal(0),
    Schema.Literal(1),
    Schema.Literal(2),
    Schema.Literal(3),
  ]),
  item1b: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2)]),
  item1c: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2)]),
  item2: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2)]),
  item3: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2), Schema.Literal(3)]),
  item4: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2), Schema.Literal(3)]),
  item5a: untestableNumberSchema([0, 1, 2, 3, 4]),
  item5b: untestableNumberSchema([0, 1, 2, 3, 4]),
  item6a: untestableNumberSchema([0, 1, 2, 3, 4]),
  item6b: untestableNumberSchema([0, 1, 2, 3, 4]),
  item7: untestableNumberSchema([0, 1, 2]),
  item8: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2)]),
  item9: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2), Schema.Literal(3)]),
  item10: untestableNumberSchema([0, 1, 2]),
  item11: Schema.Union([Schema.Literal(0), Schema.Literal(1), Schema.Literal(2)]),
});

export const nihssAssessmentSchema = nihssScoreSchema
  .pipe(
    Schema.fieldsAssign({
      untestableJustification: Schema.optional(Schema.Trim.check(Schema.isMinCodePoints(1))),
    }),
  )
  .check(
    Schema.makeFilter((assessment) => {
      const issues: Schema.FilterIssue[] = [];
      const hasUntestableItem = NIHSS_SCORE_ITEM_IDS.some(
        (item) => assessment[item] === "UNTESTABLE",
      );
      if (hasUntestableItem && !assessment.untestableJustification) {
        issues.push({
          path: ["untestableJustification"],
          issue:
            "Justifique os itens não testáveis conforme as circunstâncias permitidas pelo NIHSS.",
        });
      }

      return issues;
    }),
  );

export type NihssAssessmentInput = typeof nihssAssessmentSchema.Type;

export const nihssSeverityBandSchema = Schema.Literals([
  "none",
  "mild",
  "moderate",
  "severe",
  "very-severe",
]);
export const nihssCompletenessSchema = Schema.Literals([
  "complete",
  "partial-with-untestable-items",
]);

export const nihssRawResultSchema = Schema.Struct({
  totalScore: Schema.NullOr(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(42)),
  ),
  severity: Schema.String,
  severityBand: Schema.NullOr(nihssSeverityBandSchema),
  untestableItems: Schema.Array(Schema.String),
  guidanceNotes: Schema.Array(Schema.String),
  scoreCompleteness: nihssCompletenessSchema,
});

export type NihssRawResult = typeof nihssRawResultSchema.Type;

export const nihssResultSchema = nihssRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: clinicalInterpretationSchema,
  }),
);

export type NihssResult = typeof nihssResultSchema.Type;
