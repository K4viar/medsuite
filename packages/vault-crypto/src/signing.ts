import { createPrivateKey, createPublicKey, generateKeyPairSync, sign, verify } from "node:crypto";
import { VaultCryptoError, decodeBytes } from "./encoding";

export const deviceSignatureBytes = 3309;
const publicKeyBytes = 1974;
const privateKeyBytes = 54;
export const devicePublicKeyLength = Math.ceil((publicKeyBytes * 4) / 3);

export function generateDeviceKeys(): { publicKey: string; privateKey: string } {
  const pair = generateKeyPairSync("ml-dsa-65");
  return {
    publicKey: pair.publicKey.export({ format: "der", type: "spki" }).toString("base64url"),
    privateKey: pair.privateKey.export({ format: "der", type: "pkcs8" }).toString("base64url"),
  };
}

export function createDeviceSigner(privateKey: string, expectedPublicKey?: string) {
  const encoded = decodeBytes(privateKey, privateKeyBytes, privateKeyBytes);
  try {
    const key = createPrivateKey({ key: encoded, format: "der", type: "pkcs8" });
    if (
      key.asymmetricKeyType !== "ml-dsa-65" ||
      !key.export({ format: "der", type: "pkcs8" }).equals(encoded)
    )
      throw new VaultCryptoError("format");
    if (
      expectedPublicKey !== undefined &&
      createPublicKey(key).export({ format: "der", type: "spki" }).toString("base64url") !==
        expectedPublicKey
    )
      throw new VaultCryptoError("authentication");
    return (bytes: Uint8Array) => sign(null, bytes, key).toString("base64url");
  } catch {
    throw new VaultCryptoError("authentication");
  } finally {
    encoded.fill(0);
  }
}

export function signBytes(privateKey: string, bytes: Uint8Array): string {
  return createDeviceSigner(privateKey)(bytes);
}

export function createDeviceVerifier(publicKey: string) {
  const encoded = decodeBytes(publicKey, publicKeyBytes, publicKeyBytes);
  const key = createPublicKey({ key: encoded, format: "der", type: "spki" });
  if (
    key.asymmetricKeyType !== "ml-dsa-65" ||
    !key.export({ format: "der", type: "spki" }).equals(encoded)
  )
    throw new VaultCryptoError("format");
  return (bytes: Uint8Array, signature: string): boolean => {
    try {
      return verify(null, bytes, key, decodeDeviceSignature(signature));
    } catch {
      return false;
    }
  };
}

export function decodeDeviceSignature(signature: string): Buffer {
  return decodeBytes(signature, deviceSignatureBytes, deviceSignatureBytes);
}

export function verifyBytes(publicKey: string, bytes: Uint8Array, signature: string): boolean {
  try {
    return createDeviceVerifier(publicKey)(bytes, signature);
  } catch {
    return false;
  }
}
