import { expect, test } from "bun:test";
import { canonicalBytes, newKey, open, seal } from "../src/index";

test("canonical bytes refuse hidden serialization hooks without executing them", () => {
  let accessed = false;
  const value = Object.defineProperty({}, "toJSON", {
    get() {
      accessed = true;
      return () => "substituted";
    },
  });
  expect(() => canonicalBytes(value)).toThrow();
  expect(accessed).toBe(false);
});

test("untrusted envelope decoding refuses accessor fields before reading them", () => {
  let accessed = false;
  const key = newKey();
  const envelope = seal(key, Buffer.from("synthetic"), { vaultId: "synthetic" });
  const value = Object.defineProperty({ ...envelope }, "nonce", {
    enumerable: true,
    get() {
      accessed = true;
      return envelope.nonce;
    },
  });
  expect(() => open(key, value, { vaultId: "synthetic" })).toThrow();
  expect(accessed).toBe(false);
});
