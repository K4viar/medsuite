export interface ChaoticClinicSeedOptions {
  seed?: number;
  outputDir?: string;
}

interface SyntheticAccount {
  id: string;
  name: string;
  email: `${string}@example.invalid`;
  password: string;
}

interface SyntheticPatient {
  id: string;
  fullName: string;
  cpf: string;
  allergies: string[];
  blockingRx: { protocolId: string; alertCode: string }[];
  encounterIds: { active: string[]; completed: string[] };
}

export interface ChaoticClinicManifest {
  seed: number;
  vaultPath: string;
  recoveryPassphrase: string;
  accounts: {
    admin: SyntheticAccount;
    clinicians: [SyntheticAccount, SyntheticAccount];
    viewer: SyntheticAccount;
  };
  patients: SyntheticPatient[];
  sentinels: string[];
}

export interface ChaoticClinicHandle {
  vaultPath: string;
  manifest: ChaoticClinicManifest;
  cloneTo(targetDir: string): string;
  dispose(): void;
}

export type CreateChaoticClinicVault = (
  options?: ChaoticClinicSeedOptions,
) => Promise<ChaoticClinicHandle>;

export type { createChaoticClinicVault } from "./chaotic-clinic";
