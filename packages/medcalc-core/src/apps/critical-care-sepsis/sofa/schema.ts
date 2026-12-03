import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../shared/clinical/index";

const pao2Schema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(Schema.isLessThanOrEqualTo(700)),
);

const fio2Schema = Schema.optional(
  Schema.Finite.check(
    Schema.makeFilter((value) =>
      (value >= 0.21 && value <= 1) || (value >= 21 && value <= 100)
        ? undefined
        : "FiO2 must be expressed as fraction 0.21–1 or percentage 21–100",
    ),
  ),
);

const plateletsSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(1000)),
);
const bilirubinSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(80)),
);
const mapSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(Schema.isLessThanOrEqualTo(250)),
);
const systolicBloodPressureSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThanOrEqualTo(30)).check(Schema.isLessThanOrEqualTo(300)),
);
const respiratoryRateSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThanOrEqualTo(4)).check(Schema.isLessThanOrEqualTo(80)),
);
const dopamineDoseSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(200)),
);
const catecholamineDoseSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(5)),
);
const glasgowSchema = Schema.optional(
  Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(3))
    .check(Schema.isLessThanOrEqualTo(15)),
);
const creatinineSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(20)),
);
const urineOutputSchema = Schema.optional(
  Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(Schema.isLessThanOrEqualTo(10000)),
);

export const sofaAgentWithDoseSchema = Schema.Struct({
  inUse: Schema.Boolean,
  dose: catecholamineDoseSchema,
});

export const sofaDobutamineSchema = Schema.Struct({
  inUse: Schema.Boolean,
});

export const sofaVasoactiveStatusSchema = Schema.Literals(["none", "present"]);

export const sofaClassicInputSchema = Schema.Struct({
  mode: Schema.optional(Schema.Literal("sofa")),
  respiratory: Schema.Struct({
    pao2: pao2Schema,
    fio2: fio2Schema,
    respiratorySupport: Schema.optional(Schema.Boolean),
  }),
  coagulation: Schema.Struct({
    platelets: plateletsSchema,
  }),
  hepatic: Schema.Struct({
    bilirubin: bilirubinSchema,
  }),
  cardiovascular: Schema.Struct({
    map: mapSchema,
    vasoactiveStatus: Schema.optional(sofaVasoactiveStatusSchema),
    dopamine: Schema.Struct({
      inUse: Schema.Boolean,
      dose: dopamineDoseSchema,
    }),
    dobutamine: sofaDobutamineSchema,
    epinephrine: sofaAgentWithDoseSchema,
    norepinephrine: sofaAgentWithDoseSchema,
  }),
  neurologic: Schema.Struct({
    glasgow: glasgowSchema,
  }),
  renal: Schema.Struct({
    creatinine: creatinineSchema,
    urineOutput: urineOutputSchema,
  }),
});

export const qSofaInputSchema = Schema.Struct({
  mode: Schema.Literal("qsofa"),
  alteredMentalStatus: Schema.Boolean,
  respiratoryRateGte22: Schema.Boolean,
  systolicBloodPressureLte100: Schema.Boolean,
  glasgow: glasgowSchema,
  respiratoryRate: respiratoryRateSchema,
  systolicBloodPressure: systolicBloodPressureSchema,
});

export const sofaInputSchema = Schema.Union([sofaClassicInputSchema, qSofaInputSchema]);

export type SofaClassicInput = typeof sofaClassicInputSchema.Type;
export type SofaVasoactiveStatus = typeof sofaVasoactiveStatusSchema.Type;
export type QSofaInput = typeof qSofaInputSchema.Type;
export type SofaInput = typeof sofaInputSchema.Type;

export const sofaSystemStatusSchema = Schema.Literals(["scored", "not-evaluated"]);

const sofaSystemScoreSchema = Schema.Struct({
  status: sofaSystemStatusSchema,
  score: Schema.NullOr(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(4)),
  ),
});

export const sofaClassicRawResultSchema = Schema.Struct({
  mode: Schema.optional(Schema.Literal("sofa")),
  totalScore: Schema.NullOr(
    Schema.Finite.check(Schema.isInt())
      .check(Schema.isGreaterThanOrEqualTo(0))
      .check(Schema.isLessThanOrEqualTo(24)),
  ),
  evaluatedSystems: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(6)),
  isComplete: Schema.Boolean,
  systems: Schema.Struct({
    respiratory: sofaSystemScoreSchema.pipe(
      Schema.fieldsAssign({
        fio2Fraction: Schema.NullOr(
          Schema.Finite.check(Schema.isGreaterThan(0)).check(Schema.isLessThanOrEqualTo(1)),
        ),
        pao2Fio2Ratio: Schema.NullOr(Schema.Finite.check(Schema.isGreaterThan(0))),
        supportConsidered: Schema.NullOr(Schema.Boolean),
      }),
    ),
    coagulation: sofaSystemScoreSchema,
    hepatic: sofaSystemScoreSchema,
    cardiovascular: sofaSystemScoreSchema.pipe(
      Schema.fieldsAssign({
        appliedRule: Schema.NullOr(Schema.String),
        matchedCriteria: Schema.Array(Schema.String),
      }),
    ),
    neurologic: sofaSystemScoreSchema,
    renal: sofaSystemScoreSchema.pipe(
      Schema.fieldsAssign({
        creatinineScore: Schema.NullOr(
          Schema.Finite.check(Schema.isInt())
            .check(Schema.isGreaterThanOrEqualTo(0))
            .check(Schema.isLessThanOrEqualTo(4)),
        ),
        urineOutputScore: Schema.NullOr(
          Schema.Finite.check(Schema.isInt())
            .check(Schema.isGreaterThanOrEqualTo(0))
            .check(Schema.isLessThanOrEqualTo(4)),
        ),
        appliedRule: Schema.NullOr(Schema.String),
      }),
    ),
  }),
});

export const qSofaRawResultSchema = Schema.Struct({
  mode: Schema.Literal("qsofa"),
  score: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(3)),
  highRisk: Schema.Boolean,
  criteria: Schema.Struct({
    alteredMentalStatus: Schema.Boolean,
    respiratoryRateGte22: Schema.Boolean,
    systolicBloodPressureLte100: Schema.Boolean,
  }),
  positiveCriteria: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(3)),
});

export const sofaRawResultSchema = Schema.Union([sofaClassicRawResultSchema, qSofaRawResultSchema]);

export type SofaClassicRawResult = typeof sofaClassicRawResultSchema.Type;
export type QSofaRawResult = typeof qSofaRawResultSchema.Type;
export type SofaRawResult = typeof sofaRawResultSchema.Type;

export const sofaClassicResultSchema = sofaClassicRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: Schema.NullOr(clinicalInterpretationSchema),
  }),
);

export const qSofaResultSchema = qSofaRawResultSchema.pipe(
  Schema.fieldsAssign({
    interpretation: clinicalInterpretationSchema,
  }),
);

export const sofaResultSchema = Schema.Union([sofaClassicResultSchema, qSofaResultSchema]);

export type SofaClassicResult = typeof sofaClassicResultSchema.Type;
export type QSofaResult = typeof qSofaResultSchema.Type;
export type SofaResult = typeof sofaResultSchema.Type;
