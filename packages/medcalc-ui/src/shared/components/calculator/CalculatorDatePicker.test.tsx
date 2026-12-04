import { describe, test } from "bun:test";
import { expect } from "@playwright/test";
import { calculatorBrowser } from "../../../../test/browser";

const fixture = calculatorBrowser("date-picker");

const calendars = [
  { kind: "date", value: "2027-12-31", display: "31/12/2027" },
  { kind: "date-time", value: "2027-12-31T12:00", display: "31/12/2027 12:00" },
];

describe("CalculatorDatePicker", () => {
  test("commits native and typed selections for date and date-time pickers", async () => {
    for (const calendar of calendars) {
      const page = await fixture.page(`#${calendar.kind}`);
      try {
        await page.getByRole("textbox", { name: "Data", exact: true }).waitFor({ timeout: 10_000 });
        await page.getByLabel("Data no seletor nativo").fill(calendar.value);
        const text = page.getByRole("textbox", { name: "Data", exact: true });
        const confirmed = page.getByRole("status", { name: "Data confirmada" });
        await expect(text).toHaveValue(calendar.display);
        await expect(confirmed).toHaveText(calendar.value);

        await page.reload();
        await text.waitFor({ timeout: 10_000 });
        await text.fill(calendar.display);
        await expect(confirmed).toBeEmpty();
        await text.press("Tab");
        await expect(confirmed).toHaveText(calendar.value);
      } finally {
        await page.close();
      }
    }
  }, 30_000);
});
