import { Schema } from "effect";
import { clinicalInterpretationSchema } from "../../../../../shared/clinical/index";

export const pneumoniaDispositionInputSchema = Schema.Struct({
  ageYears: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(18))
    .check(Schema.isLessThanOrEqualTo(130)),
  sex: Schema.Literals(["male", "female"]),
  nursingHomeResident: Schema.Boolean,
  neoplasticDisease: Schema.Boolean,
  liverDisease: Schema.Boolean,
  congestiveHeartFailure: Schema.Boolean,
  cerebrovascularDisease: Schema.Boolean,
  renalDisease: Schema.Boolean,
  alteredMentalStatus: Schema.Boolean,
  respiratoryRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(4)).check(
    Schema.isLessThanOrEqualTo(80),
  ),
  systolicBloodPressure: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(40)).check(
    Schema.isLessThanOrEqualTo(300),
  ),
  temperatureC: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(25)).check(
    Schema.isLessThanOrEqualTo(45),
  ),
  pulse: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(20)).check(
    Schema.isLessThanOrEqualTo(250),
  ),
  arterialPh: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(6.5)).check(
    Schema.isLessThanOrEqualTo(8),
  ),
  bun: Schema.Struct({
    value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(300),
    ),
    unit: Schema.Literals(["bun-mg-dl", "urea-mg-dl", "urea-mmol-l"]),
  }),
  sodium: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(90)).check(
    Schema.isLessThanOrEqualTo(180),
  ),
  glucose: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(1000),
  ),
  hematocrit: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(5)).check(
    Schema.isLessThanOrEqualTo(70),
  ),
  oxygenation: Schema.Union([
    Schema.Struct({
      value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
        Schema.isLessThanOrEqualTo(700),
      ),
      unit: Schema.Literal("pao2-mm-hg"),
    }),
    Schema.Struct({
      value: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
        Schema.isLessThanOrEqualTo(100),
      ),
      unit: Schema.Literal("spo2-percent"),
    }),
  ]).annotate({ formDiscriminator: "unit" }),
  pleuralEffusion: Schema.Boolean,
});

export type PneumoniaDispositionInput = typeof pneumoniaDispositionInputSchema.Type;

export const pneumoniaDispositionResultSchema = Schema.Struct({
  score: Schema.Finite.check(Schema.isInt())
    .check(Schema.isGreaterThanOrEqualTo(0))
    .check(Schema.isLessThanOrEqualTo(500)),
  riskClass: Schema.Literals(["I", "II", "III", "IV", "V"]),
  disposition: Schema.Literals(["outpatient", "observation", "inpatient"]),
  classIByRule: Schema.Boolean,
  admissionOverrideReasons: Schema.Array(Schema.Literal("hypoxemia")).check(Schema.isMaxLength(1)),
  components: Schema.Struct({
    demographics: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(130),
    ),
    nursingHome: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
    neoplasticDisease: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(30),
    ),
    liverDisease: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(20),
    ),
    congestiveHeartFailure: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
    cerebrovascularDisease: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
    renalDisease: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
    alteredMentalStatus: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(20),
    ),
    respiratoryRate: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(20),
    ),
    systolicBloodPressure: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(20),
    ),
    temperature: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(15),
    ),
    pulse: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
    arterialPh: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(30),
    ),
    bun: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(20),
    ),
    sodium: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(20),
    ),
    glucose: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
    hematocrit: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
    oxygenation: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
    pleuralEffusion: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
      Schema.isLessThanOrEqualTo(10),
    ),
  }),
  bunMgDl: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(840),
  ),
  interpretation: clinicalInterpretationSchema,
});

export type PneumoniaDispositionResult = typeof pneumoniaDispositionResultSchema.Type;
