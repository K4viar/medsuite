import { expect, type Page } from "@playwright/test";
import type { ChaoticClinicManifest } from "../seed/contract";

export async function inspectLayout(page: Page) {
  const violations = await page.evaluate(() => {
    const errors: string[] = [];
    const root = document.documentElement;
    if (root.scrollWidth > innerWidth) errors.push(`overflow: ${root.scrollWidth} > ${innerWidth}`);
    const dialog = document.querySelector("dialog[open], [role=dialog][aria-modal=true]");
    if (dialog && !dialog.contains(document.activeElement))
      errors.push("Focus escaped open dialog");
    const scope = dialog ?? document.querySelector("main");
    if (!scope) return [...errors, "Missing main content"];
    for (const element of scope.querySelectorAll<HTMLElement>(
      "button:enabled, a[href], input:enabled, select:enabled, textarea:enabled, [role=tab]",
    )) {
      const rect = element.getBoundingClientRect();
      if (
        rect.width < 4 ||
        rect.height < 4 ||
        rect.top < 0 ||
        rect.bottom > innerHeight ||
        rect.left < 0 ||
        rect.right > innerWidth ||
        !element.checkVisibility({ visibilityProperty: true })
      )
        continue;
      const x = (rect.left + rect.right) / 2,
        y = (rect.top + rect.bottom) / 2;
      const hit = document.elementFromPoint(x, y);
      if (element.contains(hit)) continue;
      let clipped = false;
      for (
        let parent = element.parentElement;
        parent && parent !== scope;
        parent = parent.parentElement
      ) {
        const box = parent.getBoundingClientRect(),
          style = getComputedStyle(parent);
        if (
          (style.overflowX !== "visible" && (x < box.left || x > box.right)) ||
          (style.overflowY !== "visible" && (y < box.top || y > box.bottom))
        )
          clipped = true;
      }
      if (!clipped)
        errors.push(
          `Covered control "${element.getAttribute("aria-label") || element.textContent?.trim() || element.tagName}" by "${hit?.outerHTML.slice(0, 180)}"`,
        );
    }
    return errors;
  });
  expect(violations).toEqual([]);
}

export function captureErrors(page: Page) {
  const errors: string[] = [];
  page.on("pageerror", (error) => errors.push("pageerror: " + error.message));
  page.on("console", (message) => {
    if (message.type() === "error")
      errors.push("console: " + message.text() + " " + message.location().url);
  });
  page.on("response", (response) => {
    if (response.status() >= 500) errors.push(`HTTP ${response.status()} ${response.url()}`);
  });
  return errors;
}

export function formattedCpf(cpf: string) {
  return cpf.replace(/^(\d{3})(\d{3})(\d{3})(\d{2})$/u, "$1.$2.$3-$4");
}

export async function watchPatientTransitions(
  page: Page,
  manifest: ChaoticClinicManifest,
  errors: string[],
) {
  await page.exposeFunction("reportMismatchedChart", (message: string) => errors.push(message));
  await page.addInitScript(
    (patients) => {
      const seen = new Set<string>();
      let pending = false;
      const inspect = () => {
        pending = false;
        const id = location.pathname.match(/^\/patients\/([^/]+)$/u)?.[1];
        const expected = patients.find((patient) => patient.id === id);
        const heading = document.querySelector<HTMLElement>("main h1");
        if (
          !expected ||
          !heading ||
          !patients.some((patient) => patient.fullName === heading.innerText)
        )
          return;
        const identity = heading.parentElement?.parentElement?.innerText ?? "";
        const mismatched =
          heading.innerText !== expected.fullName || !identity.includes(expected.cpf);
        if (mismatched && !seen.has(id!)) {
          seen.add(id!);
          const bridge: Window & { reportMismatchedChart?: (message: string) => Promise<void> } =
            window;
          void bridge.reportMismatchedChart?.(
            "Patient header disagreed with active route " + location.pathname + ": " + identity,
          );
        }
      };
      new MutationObserver(() => {
        if (!pending) {
          pending = true;
          requestAnimationFrame(inspect);
        }
      }).observe(document, { subtree: true, childList: true, characterData: true });
    },
    manifest.patients.map((patient) => ({
      id: patient.id,
      fullName: patient.fullName,
      cpf: formattedCpf(patient.cpf),
    })),
  );
}

export async function inspectPatient(
  page: Page,
  manifest: ChaoticClinicManifest,
  index: number | null,
) {
  if (index === null) {
    expect(new URL(page.url()).pathname).not.toMatch(/^\/patients\/.+/u);
    return;
  }
  const expected = manifest.patients[index]!;
  expect(new URL(page.url()).pathname).toBe("/patients/" + expected.id);
  const heading = page.locator("main h1").first();
  await expect(heading).toHaveText(expected.fullName);
  await expect(heading.locator("../..")).toContainText(formattedCpf(expected.cpf));
  const text = await page.locator("main").innerText();
  for (const other of manifest.patients) {
    if (other.id !== expected.id) {
      expect(text).not.toContain(formattedCpf(other.cpf));
      expect(text).not.toContain("Registro sintético [" + other.cpf + "]");
    }
  }
}
