import { Schema } from "effect";
import { VaultPassphraseInputSchema } from "../packages/contracts/src/vault";
export async function recoveryInput(): Promise<string> {
  const value = await protectedVaultInput(VaultPassphraseInputSchema);
  return value.passphrase;
}

export async function protectedVaultInput<A>(schema: Schema.Decoder<A>): Promise<A> {
  const chunks: Uint8Array[] = [];
  let total = 0;
  try {
    for await (const value of Bun.stdin.stream()) {
      total += value.byteLength;
      if (total > 8192) {
        value.fill(0);
        throw new Error("input");
      }
      chunks.push(value);
    }
    const bytes = Buffer.concat(chunks);
    try {
      const value: unknown = JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(bytes));
      return Schema.decodeUnknownSync(schema, { onExcessProperty: "error" })(value);
    } finally {
      bytes.fill(0);
    }
  } finally {
    for (const chunk of chunks) chunk.fill(0);
  }
}
