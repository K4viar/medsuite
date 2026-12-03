import { expect, it } from "bun:test";
import { stableJsonStringify } from "../src/json";
it("compares restored form payloads independently of object insertion order without changing array semantics", () => {
  const local = {
    medicationName: "SYNTHETIC",
    dosage: "one",
    details: { notes: "text", enabled: true },
    items: [{ name: "a", count: 1 }],
  };
  const restored = {
    details: { enabled: true, notes: "text" },
    dosage: "one",
    items: [{ count: 1, name: "a" }],
    medicationName: "SYNTHETIC",
  };
  expect(JSON.stringify(local)).not.toBe(JSON.stringify(restored));
  expect(stableJsonStringify(local)).toBe(stableJsonStringify(restored));
  expect(stableJsonStringify(["a", "b"])).not.toBe(stableJsonStringify(["b", "a"]));
});
