import { beforeAll, describe, expect, it } from "bun:test";
import { expect as expectBrowser, type Locator } from "@playwright/test";
import { fileURLToPath } from "node:url";
import { build } from "vite";
import { calculatorBrowser } from "./browser";

async function textArea(input: Locator) {
  return input.evaluate((node) => {
    const rect = node.getBoundingClientRect();
    const style = getComputedStyle(node);
    return {
      left: rect.left + parseFloat(style.borderLeftWidth) + parseFloat(style.paddingLeft),
      right: rect.right - parseFloat(style.borderRightWidth) - parseFloat(style.paddingRight),
      valueClipped: node.scrollWidth > node.clientWidth,
      top: rect.top,
      bottom: rect.bottom,
    };
  });
}

describe("number input unit layout", () => {
  const fixture = calculatorBrowser("number-input");
  let css: string;

  beforeAll(async () => {
    const web = new URL("../../../apps/web/", import.meta.url);
    const bundle = await build({
      root: fileURLToPath(web),
      logLevel: "error",
      build: {
        write: false,
        rolldownOptions: { input: fileURLToPath(new URL("src/styles.css", web)) },
      },
    });
    if (!("output" in bundle)) throw new Error("Expected a Web build");
    const sheet = bundle.output.find((file) => file.fileName.endsWith(".css"));
    if (sheet?.type !== "asset" || typeof sheet.source !== "string")
      throw new Error("Missing Web stylesheet");
    css = sheet.source;
  });

  it("fits and updates the visible unit in default and compact fields", async () => {
    for (const size of ["default", "compact"] as const) {
      const page = await fixture.page(`#${size}`, { viewport: { width: 320, height: 640 } });
      try {
        await page.addStyleTag({ content: css });
        const input = page.getByRole("textbox", { name: "Medida" });
        const select = page.getByRole("combobox", { name: "Unidade" });
        async function availableWidth(unit: string) {
          await select.selectOption(unit);
          await expectBrowser(input).toHaveAccessibleDescription(`Unidade: ${unit}`);
          await expectBrowser(input).toHaveCSS("font-weight", "500");
          const area = await textArea(input);
          const label = await page.getByText(unit, { exact: true }).evaluate((node) => {
            const glyphs = document.createRange();
            glyphs.selectNodeContents(node);
            const text = glyphs.getBoundingClientRect();
            return {
              left: text.left,
              top: text.top,
              bottom: text.bottom,
              clipped: node.scrollWidth > node.clientWidth,
            };
          });
          expect(label.clipped).toBe(false);
          expect(label.top).toBeGreaterThanOrEqual(area.top);
          expect(label.bottom).toBeLessThanOrEqual(area.bottom);
          expect(area.right).toBeLessThanOrEqual(label.left);
          expect(area.valueClipped).toBe(false);
          return area.right - area.left;
        }
        const long = await availableWidth("mL/min/1,73 m²");
        const short = await availableWidth("mg/dL");
        expect(short).toBeGreaterThan(long);
        await select.selectOption("");
        await expectBrowser(page.getByText("mg/dL", { exact: true })).toHaveCount(0);
        await expectBrowser(input).toHaveValue("123,45");
        await expectBrowser(input).toHaveCSS("font-weight", "500");
        const area = await textArea(input);
        expect(area.right - area.left).toBeGreaterThan(short);
      } finally {
        await page.close();
      }
    }
  });
});
