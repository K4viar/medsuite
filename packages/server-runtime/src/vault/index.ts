export {
  PasswordKeyEnvelopeSchema,
  VaultMetaSchema,
  parseVaultMeta,
  readVaultMeta,
  vaultMetaPath,
  writeVaultMetaAtomic,
} from "./meta-store";
export type { OsKeyringMetaEnvelope, VaultMeta } from "./meta-store";
export { createSystemOsKeyring } from "./os-keyring";
export type { OsKeyringAdapter, OsKeyringAvailability } from "./os-keyring";
export { VaultManager, buildVaultMetaForKey } from "./manager";
export type { CreateVaultManagerInput, VaultManagerOptions } from "./manager";
