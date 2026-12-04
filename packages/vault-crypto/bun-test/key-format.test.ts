import { expect, test } from "bun:test";
import { generateDeviceKeys, signBytes, verifyBytes } from "../src/index";

test("device identities refuse DER trailing bytes instead of accepting alternate key encodings", () => {
  const keys = generateDeviceKeys();
  const message = Buffer.from("synthetic device identity");
  const signature = signBytes(keys.privateKey, message);
  expect(verifyBytes(keys.publicKey, message, signature)).toBe(true);
  expect(verifyBytes(append(keys.publicKey), message, signature)).toBe(false);
  expect(() => signBytes(append(keys.privateKey), message)).toThrow();
});
function append(key: string): string {
  return Buffer.concat([Buffer.from(key, "base64url"), Buffer.from([0])]).toString("base64url");
}
