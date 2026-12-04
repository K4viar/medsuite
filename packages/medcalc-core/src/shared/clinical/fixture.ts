export interface ClinicalFixture<TInput, TResult> {
  id: string;
  label: string;
  description?: string;
  input: TInput;
  expected: TResult;
}
