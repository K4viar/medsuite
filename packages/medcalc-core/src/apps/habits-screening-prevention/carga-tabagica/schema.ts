import { Schema } from "effect";
import { simpleCalculatorResultSchema } from "../../../shared/clinical/index";

export const cargaTabagicaInputSchema = Schema.Struct({
  cigarettesPerDay: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(200),
  ),
  yearsSmoked: Schema.Finite.check(Schema.isGreaterThanOrEqualTo(0)).check(
    Schema.isLessThanOrEqualTo(100),
  ),
}).check(
  Schema.makeFilter((input) => {
    const issues: Schema.FilterIssue[] = [];
    const hasCigarettes = input.cigarettesPerDay > 0;
    const hasYears = input.yearsSmoked > 0;
    if (hasCigarettes === hasYears) return issues;

    issues.push({
      path: hasCigarettes ? ["yearsSmoked"] : ["cigarettesPerDay"],
      issue: "Informe ambos os componentes da exposição ou mantenha ambos em zero.",
    });

    return issues;
  }),
);

export const cargaTabagicaResultSchema = simpleCalculatorResultSchema.pipe(
  Schema.fieldsAssign({
    packYears: Schema.Finite,
  }),
);

export type CargaTabagicaInput = typeof cargaTabagicaInputSchema.Type;
export type CargaTabagicaResult = typeof cargaTabagicaResultSchema.Type;
