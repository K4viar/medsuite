import { expect, test } from "bun:test";
import {
  calendarDays,
  civilDate,
  layoutDayAppointments,
  moveCalendarPeriod,
  timelineFraction,
  timelineStart,
  timelineEnd,
} from "../src/agenda-calendar";

test("week and month views share Monday-first civil-date boundaries", () => {
  expect(calendarDays("week", "2026-11-25")).toEqual([
    "2026-11-23",
    "2026-11-24",
    "2026-11-25",
    "2026-11-26",
    "2026-11-27",
    "2026-11-28",
    "2026-11-29",
  ]);
  const month = calendarDays("month", "2026-11-25");
  expect(month[0]).toBe("2026-10-26");
  expect(month.at(-1)).toBe("2026-12-06");
  expect(month.length % 7).toBe(0);
  expect(civilDate(month[0]!).getDay()).toBe(1);
  expect(moveCalendarPeriod("month", "2026-01-31", 1)).toBe("2026-02-01");
  expect(moveCalendarPeriod("week", "2026-12-30", 1)).toBe("2027-01-06");
  expect(calendarDays("month", "2024-02-15")).toContain("2024-02-29");
});

const item = (id: string, hour: number, minute: number, durationMinutes: number) => ({
  id,
  startsAt: new Date(2026, 10, 25, hour, minute).toISOString(),
  durationMinutes,
});

test("overlapping appointments are assigned non-overlapping lanes, preserving outside-hours records", () => {
  const a = item("a", 9, 0, 60),
    b = item("b", 9, 15, 30);
  const c = item("c", 10, 0, 30),
    d = item("d", 21, 0, 30);
  const result = layoutDayAppointments([d, b, c, a]);
  expect(result.outside.map((x) => x.id)).toEqual(["d"]);
  expect(result.timed.map((x) => [x.appointment.id, x.lane, x.columns])).toEqual([
    ["a", 0, 2],
    ["b", 1, 2],
    ["c", 0, 1],
  ]);
  expect(timelineFraction(timelineStart)).toBe(0);
  expect(timelineFraction(timelineEnd)).toBe(1);
});
