import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../../shared/clinical/index";

const finding = Schema.optional(Schema.Boolean);

export const pecarnInputSchema = Schema.Struct({
  ageMonths: Schema.Finite.check(Schema.isInt()).check(Schema.isGreaterThanOrEqualTo(0)),
  hoursSinceInjury: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)),
  gcs: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(3))
    .check(Schema.isLessThanOrEqualTo(15)),
  bluntInjury: finding,
  penetratingInjury: finding,
  trivialInjury: finding,
  brainTumor: finding,
  neurologicalDisorder: finding,
  priorNeuroimaging: finding,
  ventricularShunt: finding,
  bleedingDisorder: finding,
  suspectedAbuse: finding,
  alteredMentalStatus: finding,
  palpableSkullFracture: finding,
  basilarSkullFractureSigns: finding,
  nonFrontalScalpHematoma: finding,
  lossOfConsciousness: finding,
  notActingNormally: finding,
  vomiting: finding,
  severeHeadache: finding,
  mechanism: Schema.optional(Schema.Literals(["fall", "severe", "other"])),
  fallHeightMeters: Schema.optional(Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0))),
  lossOfConsciousnessSeconds: Schema.optional(Schema.Finite.check(Schema.isGreaterThan(0))),
}).check(
  Schema.makeFilter(({ lossOfConsciousness, lossOfConsciousnessSeconds }) => {
    const issues: Schema.FilterIssue[] = [];
    if (lossOfConsciousness === false && lossOfConsciousnessSeconds !== undefined) {
      const message =
        "A duração positiva é incompatível com perda de consciência marcada como ausente.";
      issues.push({ path: ["lossOfConsciousness"], issue: message });
      issues.push({ path: ["lossOfConsciousnessSeconds"], issue: message });
    }

    return issues;
  }),
);

export type PecarnInput = typeof pecarnInputSchema.Type;

export const pecarnResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    risk: Schema.Literals(["not-applicable", "incomplete", "very-low", "intermediate", "high"]),
    ageBranch: Schema.Literals(["under-2", "2-and-older"]),
    inapplicabilityReasons: Schema.Array(Schema.String),
  }),
);
