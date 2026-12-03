import { expect, test } from "bun:test";
import { summarize } from "./ui";

test("the per-interaction 50 ms gate uses the nearest rank and requires all twenty samples", () => {
  const atLimit = [800, ...Array<number>(18).fill(16), 50];
  expect(summarize(atLimit, 50)).toMatchObject({ p95Ms: 50, passed: true });
  expect(summarize([800, ...Array<number>(18).fill(16), 51], 50)).toMatchObject({
    p95Ms: 51,
    passed: false,
  });
  expect(summarize(atLimit.slice(1), 50).passed).toBe(false);
  expect(summarize(Array<number>(20).fill(350), null).passed).toBe(true);
});
