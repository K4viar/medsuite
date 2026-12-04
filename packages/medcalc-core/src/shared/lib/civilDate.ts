interface CivilDate {
  year: number;
  month: number;
  day: number;
}

function isValidCivilDate(date: CivilDate): boolean {
  if (
    !Number.isInteger(date.year) ||
    !Number.isInteger(date.month) ||
    !Number.isInteger(date.day)
  ) {
    return false;
  }
  if (date.month < 1 || date.month > 12) return false;
  if (date.day < 1 || date.day > 31) return false;

  const localDate = new Date(date.year, date.month - 1, date.day);
  return (
    localDate.getFullYear() === date.year &&
    localDate.getMonth() === date.month - 1 &&
    localDate.getDate() === date.day
  );
}

export function fromIsoDate(value: string): CivilDate | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value);
  if (!match) return null;

  const [, yearRaw, monthRaw, dayRaw] = match;
  const year = Number(yearRaw);
  const month = Number(monthRaw);
  const day = Number(dayRaw);

  const date = { year, month, day };
  return isValidCivilDate(date) ? date : null;
}
