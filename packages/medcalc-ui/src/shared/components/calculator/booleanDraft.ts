type NegativeAnswerField<T> = {
  [Field in keyof T]-?: false extends T[Field] ? Field : never;
}[keyof T];

export function prefillUnconfirmedBooleanDraft<T extends object>(
  draft: T,
  fields: readonly NegativeAnswerField<T>[],
): T {
  return { ...draft, ...Object.fromEntries(fields.map((field) => [field, false])) };
}
