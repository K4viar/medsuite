import { afterEach, setDefaultTimeout, test } from "bun:test";
import { expect, type Page } from "@playwright/test";
import { calculatorBrowser } from "../../../test/browser";

setDefaultTimeout(15_000);
const fixture = calculatorBrowser("preferences");
const a = "sofa/sofa";
const b = "sofa/qsofa";
const pages: Page[] = [];
afterEach(async () => {
  await Promise.all(pages.splice(0).map((page) => page.context().close()));
});

async function tabs() {
  const main = await fixture.page();
  pages.push(main);
  const popup = main.waitForEvent("popup");
  await main.evaluate(() => {
    window.open(location.href);
  });
  const other = await popup;
  await Promise.all(
    [main, other].map((tab) =>
      expect(tab.getByRole("button", { name: "Limpar recentes" })).toBeVisible(),
    ),
  );
  return { main, other };
}

async function writePair(
  other: Page,
  first: string,
  second: string,
  popupFirst = false,
  deliver = false,
) {
  const deliveredBeforeSecondWrite = await other.evaluate(
    async (schedule) => {
      const opener: Window = window.opener;
      const [writer, follower] = schedule.popupFirst ? [window, opener] : [opener, window];
      const firstButton = writer.document.getElementById(schedule.first);
      const secondButton = follower.document.getElementById(schedule.second);
      if (!firstButton || !secondButton) throw new Error("Missing preference control");
      const settled = new Promise<void>((r) =>
        secondButton.addEventListener("settled", () => r(), { once: true }),
      );
      const state = () =>
        [...follower.document.querySelectorAll("output")]
          .map((output) => output.textContent)
          .join("|");
      const stale = state();
      let before = false;
      const writeSecond = () => {
        before = state() !== stale;
        secondButton.click();
      };
      firstButton.addEventListener(
        "settled",
        () => {
          if (!schedule.deliver || state() !== stale) {
            writeSecond();
            return;
          }
          const observer = new MutationObserver(() => {
            if (state() === stale) return;
            observer.disconnect();
            writeSecond();
          });
          observer.observe(follower.document.body, {
            subtree: true,
            childList: true,
            characterData: true,
          });
        },
        { once: true },
      );
      firstButton.click();
      await settled;
      return before;
    },
    { first, second, popupFirst, deliver },
  );
  expect(deliveredBeforeSecondWrite).toBe(deliver);
}

const favorites = (tab: Page, screen = "principal") => tab.getByLabel(`Favoritas ${screen}`);
const recent = (tab: Page) => tab.getByLabel("Recentes principal");

for (const popupFirst of [false, true]) {
  for (const delivered of [false, true]) {
    test(`cross-tab favorites preserve both commits (popup first ${popupFirst}, notification delivered ${delivered})`, async () => {
      const { main, other } = await tabs();
      const [first, second] = popupFirst ? [b, a] : [a, b];
      await writePair(other, `favorita-${first}`, `favorita-${second}`, popupFirst, delivered);
      await expect(favorites(main)).toHaveText(`${first}, ${second}`);
      await expect(favorites(other)).toHaveText(`${first}, ${second}`);
      await main.reload();
      await expect(favorites(main)).toHaveText(`${first}, ${second}`);
    });
  }
}

test("toggle, open and clear use the latest persisted preferences before the storage notification", async () => {
  const { main, other } = await tabs();
  await writePair(other, `favorita-${a}`, `favorita-${a}`);
  await expect(favorites(main)).toBeEmpty();
  await writePair(other, `abrir-${a}`, `abrir-${b}`);
  await expect(recent(main)).toHaveText(`${b}, ${a}`);
  await other.getByRole("button", { name: `Abrir ${b}` }).click();
  await expect(recent(other)).toHaveText(`${b}, ${a}`);
  await writePair(other, `favorita-${b}`, "limpar");
  await expect(recent(main)).toBeEmpty();
  await expect(favorites(main)).toHaveText(b);
});

test("mounted readers follow storage changes, clear, and writes made while both screens were unmounted", async () => {
  const { main, other } = await tabs();
  await other.getByRole("button", { name: `Favoritar ${a}` }).click();
  await expect(favorites(main)).toHaveText(a);
  await expect(favorites(main, "secundária")).toHaveText(a);
  await main.getByRole("button", { name: "principal" }).click();
  await other.evaluate(() => localStorage.clear());
  await expect(favorites(main, "secundária")).toBeEmpty();
  await main.getByRole("button", { name: "secundária" }).click();
  const peerEdit = other.getByRole("button", { name: `Favoritar ${b}` });
  await peerEdit.click();
  await expect(peerEdit).not.toHaveAttribute("aria-busy", "true");
  await main.getByRole("button", { name: "principal" }).click();
  await expect(favorites(main)).toHaveText(b);
});

async function abortWrites(tab: Page) {
  await tab.evaluate(() => {
    const descriptor = Object.getOwnPropertyDescriptor(IDBObjectStore.prototype, "put");
    if (!descriptor || typeof descriptor.value !== "function")
      throw new Error("Missing IndexedDB put method");
    IDBObjectStore.prototype.put = function (...args) {
      const request: ReturnType<IDBObjectStore["put"]> = Reflect.apply(
        descriptor.value,
        this,
        args,
      );
      request.onsuccess = () => this.transaction.abort();
      return request;
    };
    window.addEventListener(
      "allow-writes",
      () => {
        Object.defineProperty(IDBObjectStore.prototype, "put", descriptor);
      },
      { once: true },
    );
  });
}

test("aborted writes retain preferences through remount and the next successful write", async () => {
  const { main, other } = await tabs();
  await abortWrites(main);
  await main.getByRole("button", { name: `Favoritar ${a}` }).click();
  await main.getByRole("button", { name: `Favoritar ${b}` }).click();
  await main.getByRole("button", { name: `Abrir ${a}` }).click();
  await expect(recent(main)).toHaveText(a);
  await main.getByRole("button", { name: "Limpar recentes" }).click();
  const primary = main.getByRole("button", { name: "principal" });
  await primary.click();
  await main.getByRole("button", { name: "secundária" }).click();
  await primary.click();
  await expect(favorites(main)).toHaveText(`${a}, ${b}`);
  await expect(recent(main)).toBeEmpty();
  await expect(favorites(other)).toBeEmpty();
  await main.evaluate(() => {
    window.dispatchEvent(new Event("allow-writes"));
  });
  await main.getByRole("button", { name: `Abrir ${b}` }).click();
  await expect(favorites(other)).toHaveText(`${a}, ${b}`);
  await expect(recent(other)).toHaveText(b);
  await writePair(other, `favorita-${b}`, `favorita-${b}`, true);
  await expect(favorites(main)).toHaveText(`${a}, ${b}`);
});

test("an unavailable read preserves the visible preferences and further edits", async () => {
  const { main, other } = await tabs();
  await main.getByRole("button", { name: `Favoritar ${a}` }).click();
  await expect(favorites(other)).toHaveText(a);
  await main.evaluate(() => {
    const open = indexedDB.open.bind(indexedDB);
    indexedDB.open = () => {
      throw new DOMException("Storage unavailable", "SecurityError");
    };
    window.addEventListener(
      "allow-reads",
      () => {
        indexedDB.open = open;
      },
      { once: true },
    );
  });
  await other.getByRole("button", { name: `Favoritar ${a}` }).click();
  await expect(favorites(other)).toBeEmpty();
  await expect(favorites(main)).toHaveText(a);
  await main.getByRole("button", { name: `Favoritar ${b}` }).click();
  await expect(favorites(main)).toHaveText(`${a}, ${b}`);
  await expect(favorites(other)).toBeEmpty();
  await main.evaluate(() => {
    window.dispatchEvent(new Event("allow-reads"));
  });
  await main.getByRole("button", { name: `Abrir ${b}` }).click();
  await expect(recent(other)).toHaveText(b);
  await expect(favorites(other)).toHaveText(b);
});

test("unknown calculators and storage events outside the preferences key leave the screen alone", async () => {
  const { main, other } = await tabs();
  await main.getByRole("button", { name: "Favoritar removed" }).click();
  await main.getByRole("button", { name: "Abrir removed" }).click();
  await expect(favorites(other)).toBeEmpty();
  await main.evaluate(async () => {
    const frame = document.createElement("iframe");
    document.body.append(frame);
    if (!frame.contentWindow) throw new Error("Missing same-origin frame");
    const writer = frame.contentWindow;
    async function writeUnrelated(area: "localStorage" | "sessionStorage", key: string) {
      const delivered = new Promise<void>((r) =>
        window.addEventListener("storage", () => r(), { once: true }),
      );
      writer[area].setItem(key, "1");
      await delivered;
    }
    await writeUnrelated("localStorage", "unrelated");
    await writeUnrelated("sessionStorage", "medcalc-tools");
    frame.remove();
  });
  await expect(favorites(main)).toBeEmpty();
  await expect(favorites(other)).toBeEmpty();
});

test("overlapping favorites survive independent renderer writes on an HTTP clinic hub", async () => {
  const main = await fixture.page();
  pages.push(main);
  const origin = new URL(main.url()).origin;
  await main.context().route("http://clinic.test/**", async (route) => {
    const url = new URL(route.request().url());
    await route.fulfill({
      response: await route.fetch({ url: origin + url.pathname + url.search }),
    });
  });
  await main.goto("http://clinic.test/");
  expect(await main.evaluate(() => window.isSecureContext)).toBe(false);
  const opened = main.context().waitForEvent("page");
  await main.evaluate(() => {
    window.open(location.href, "_blank", "noopener");
  });
  const other = await opened;
  await other.getByRole("button", { name: "Limpar recentes" }).waitFor();
  const ready = main.getByRole("button", { name: "Limpar recentes" });
  await ready.click();
  await expect(ready).not.toHaveAttribute("aria-busy", "true");
  const debuggerSession = await main.context().newCDPSession(main);
  await debuggerSession.send("Debugger.enable");
  const paused = new Promise<true>((resolve) =>
    debuggerSession.once("Debugger.paused", () => resolve(true)),
  );
  for (const expression of ["Storage.prototype.setItem", "IDBObjectStore.prototype.put"]) {
    const { result } = await debuggerSession.send("Runtime.evaluate", { expression });
    if (!result.objectId) throw new Error(`Missing Chromium method ${expression}`);
    await debuggerSession.send("Debugger.setBreakpointOnFunctionCall", {
      objectId: result.objectId,
    });
  }
  const first = main.evaluate(() => {
    const button = document.getElementById("favorita-sofa/sofa");
    if (!button) throw new Error("Missing favorite control");
    const done = new Promise<void>((resolve) =>
      button.addEventListener("settled", () => resolve(), { once: true }),
    );
    button.click();
    return done;
  });
  const peer = other.getByRole("button", { name: `Favoritar ${b}` });
  try {
    await Promise.race([paused, first]);
    await peer.click();
  } finally {
    await debuggerSession.send("Debugger.disable");
    await debuggerSession.detach();
  }
  await first;
  await expect(peer).not.toHaveAttribute("aria-busy", "true");
  await Promise.all([main.reload(), other.reload()]);
  const both = /^(sofa\/sofa, sofa\/qsofa|sofa\/qsofa, sofa\/sofa)$/;
  await expect(favorites(main)).toHaveText(both);
  await expect(favorites(other)).toHaveText(await favorites(main).innerText());
});

test("recovery merges pending changes with favorites committed by another tab", async () => {
  const { main, other } = await tabs();
  await abortWrites(main);
  const favorite = main.getByRole("button", { name: `Favoritar ${a}` });
  await favorite.click();
  await expect(favorite).not.toHaveAttribute("aria-busy", "true");
  await expect(favorites(main)).toHaveText(a);
  await expect(favorites(other)).toBeEmpty();

  await other.getByRole("button", { name: `Favoritar ${b}` }).click();
  await expect(favorites(other)).toHaveText(b);
  await main.evaluate(() => {
    window.dispatchEvent(new Event("allow-writes"));
  });
  await main.getByRole("button", { name: `Abrir ${a}` }).click();
  await expect(recent(other)).toHaveText(a);
  await expect(favorites(other)).toHaveText(`${b}, ${a}`);
});

test("imports saved calculator preferences once and keeps subsequent commits on reload", async () => {
  const seed = await fixture.page();
  pages.push(seed);
  const browser = seed.context().browser();
  if (!browser) throw new Error("Missing Chromium browser");
  const context = await browser.newContext();
  try {
    await context.addInitScript(() => {
      localStorage.setItem(
        "medcalc-tools",
        JSON.stringify({
          favorites: ["sofa/sofa"],
          recent: [{ key: "sofa/sofa", openedAt: 1 }],
        }),
      );
    });
    const page = await context.newPage();
    await page.goto(seed.url());
    await expect(favorites(page)).toHaveText(a);
    await expect(recent(page)).toHaveText(a);
    const favorite = page.getByRole("button", { name: `Favoritar ${b}` });
    await favorite.click();
    await expect(favorite).not.toHaveAttribute("aria-busy", "true");
    await page.reload();
    await expect(favorites(page)).toHaveText(`${a}, ${b}`);
    await expect(recent(page)).toHaveText(a);
  } finally {
    await context.close();
  }
});
