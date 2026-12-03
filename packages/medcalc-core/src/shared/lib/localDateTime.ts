import { fromIsoDate } from "./civilDate";

/** Parse an explicit local date and time without Date's rollover or date-only defaults. */
export function parseLocalDateTime(value: string): Date | null {
  const match = /^(\d{4}-\d{2}-\d{2})T(\d{2}):(\d{2})(?::(\d{2}))?$/.exec(value);
  if (!match?.[1]) return null;
  const date = fromIsoDate(match[1]);
  const hours = Number(match[2]);
  const minutes = Number(match[3]);
  const seconds = Number(match[4] ?? 0);
  if (!date || hours > 23 || minutes > 59 || seconds > 59) return null;
  const parsed = new Date(date.year, date.month - 1, date.day, hours, minutes, seconds);
  return parsed.getFullYear() === date.year &&
    parsed.getMonth() === date.month - 1 &&
    parsed.getDate() === date.day &&
    parsed.getHours() === hours &&
    parsed.getMinutes() === minutes &&
    parsed.getSeconds() === seconds
    ? parsed
    : null;
}
