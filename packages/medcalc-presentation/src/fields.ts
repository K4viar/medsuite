import type { FormInputResult } from "./formInputResult";
import type { SimpleFormState } from "./simpleForm";

type BooleanPolicy = "checklist-draft" | "required-explicit" | "optional-unknown";

export type SimpleCalculatorField = { section?: string } & (
  | {
      kind: "number";
      name: string;
      label: string;
      defaultValue?: string;
      helper?: string;
      placeholder?: string;
      unit?: string;
      unitBy?: { field: string; values: Readonly<Record<string, string>> };
      allowNegative?: boolean;
      min?: number;
      max?: number;
      step?: number;
      clearFieldsOnChange?: readonly string[];
    }
  | {
      kind: "integer";
      name: string;
      label: string;
      defaultValue?: string;
      helper?: string;
      placeholder?: string;
      unit?: string;
      unitBy?: { field: string; values: Readonly<Record<string, string>> };
      allowNegative?: boolean;
      min?: number;
      max?: number;
      step?: number;
      clearFieldsOnChange?: readonly string[];
    }
  | {
      kind: "date" | "datetime-local" | "text";
      name: string;
      label: string;
      defaultValue?: string;
      helper?: string;
      placeholder?: string;
      min?: string;
      max?: string;
    }
  | {
      kind: "select";
      name: string;
      label: string;
      defaultValue?: string;
      helper?: string;
      placeholder?: string;
      options: { value: string; label: string }[];
      clearFieldsOnChange?: readonly string[];
    }
  | {
      kind: "yes-no";
      booleanPolicy?: BooleanPolicy;
      name: string;
      label: string;
      defaultValue?: "yes" | "no" | "";
      helper?: string;
      placeholder?: string;
      clearFieldsOnChange?: readonly string[];
    }
  | {
      kind: "checkbox";
      booleanPolicy?: BooleanPolicy;
      name: string;
      label: string;
      defaultValue?: boolean;
      helper?: string;
    }
);

export function usesChecklistDraft(field: SimpleCalculatorField) {
  return (
    (field.kind === "yes-no" || field.kind === "checkbox") &&
    (field.booleanPolicy ?? "checklist-draft") === "checklist-draft"
  );
}

export function groupFields(fields: readonly SimpleCalculatorField[]) {
  const groups: { section: string | undefined; fields: SimpleCalculatorField[] }[] = [];
  for (const field of fields) {
    const previous = groups.at(-1);
    if (previous && previous.section === field.section) previous.fields.push(field);
    else groups.push({ section: field.section, fields: [field] });
  }
  return groups;
}

export function buildInitialState(fields: readonly SimpleCalculatorField[]): SimpleFormState {
  return Object.fromEntries(
    fields.map((field) => [
      field.name,
      field.kind === "checkbox"
        ? usesChecklistDraft(field)
          ? (field.defaultValue ?? false)
          : undefined
        : field.kind === "yes-no"
          ? usesChecklistDraft(field)
            ? (field.defaultValue ?? "no")
            : undefined
          : (field.defaultValue ?? ""),
    ]),
  );
}

export function reviewSimpleForm<TInput>(
  activeFields: readonly SimpleCalculatorField[],
  form: SimpleFormState,
  candidate: FormInputResult<TInput>,
  {
    requiresDefaultConfirmation,
    hasConfirmedDefaults,
  }: Readonly<{
    requiresDefaultConfirmation: boolean;
    hasConfirmedDefaults: boolean;
  }>,
) {
  const unansweredFields = activeFields.filter((field) => {
    const raw = form[field.name];
    return field.kind === "checkbox"
      ? typeof raw !== "boolean"
      : field.kind === "yes-no" && raw !== "yes" && raw !== "no";
  });
  const missingRequiredAnswers = unansweredFields.filter(
    (field) =>
      (field.kind === "checkbox" || field.kind === "yes-no") &&
      field.booleanPolicy !== "optional-unknown",
  );
  const parsed: FormInputResult<TInput> = missingRequiredAnswers.length
    ? {
        ...candidate,
        input: null,
        status: candidate.status === "invalid" ? "invalid" : "incomplete",
        fieldErrors: {
          ...candidate.fieldErrors,
          ...Object.fromEntries(
            missingRequiredAnswers.map((field) => [
              field.name,
              candidate.fieldErrors[field.name] ?? `${field.label}: selecione Sim ou Não.`,
            ]),
          ),
        },
      }
    : candidate;
  const checkboxCount = activeFields.filter(
    (field) => field.kind === "checkbox" || field.kind === "yes-no",
  ).length;
  const confirmedCheckboxCount =
    checkboxCount -
    unansweredFields.length -
    (!hasConfirmedDefaults
      ? activeFields.filter(
          (field) => usesChecklistDraft(field) && !unansweredFields.includes(field),
        ).length
      : 0);
  const firstDraftField = activeFields.find(
    (field) =>
      usesChecklistDraft(field) && form[field.name] !== undefined && form[field.name] !== "",
  );
  const hasUnconfirmedDefaults =
    requiresDefaultConfirmation && !hasConfirmedDefaults && firstDraftField !== undefined;
  const input = hasUnconfirmedDefaults ? null : parsed.input;

  return {
    parsed,
    missingRequiredAnswers,
    checkboxCount,
    confirmedCheckboxCount,
    firstDraftField,
    hasUnconfirmedDefaults,
    input,
  };
}
