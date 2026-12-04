export const METHOD_LABELS = {
  DUM: "DUM",
  USG: "USG",
  IG_MANUAL: "IG manual",
} as const;

export function formatCivilDate(date: string): string {
  const [year, month, day] = date.split("-");
  return year && month && day ? day + "/" + month + "/" + year : date;
}
