export interface FormInputIssue {
  path: string[];
  code: string;
  message: string;
}

export type FormInputResult<TInput> = (
  { status: "valid" | "partial"; input: TInput } | { status: "incomplete" | "invalid"; input: null }
) & {
  fieldErrors: Record<string, string>;
  formErrors?: string[];
  activeFieldNames?: readonly string[];
  issues?: FormInputIssue[];
};
