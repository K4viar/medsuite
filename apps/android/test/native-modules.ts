import { mock } from "bun:test";

export const snapshotSelectors = new Map<
  string,
  (artifact: string | null, deadline: number) => Promise<string | null>
>();
export const patientFilePicker = {
  choose: async (): Promise<unknown> => null,
  save: async (): Promise<boolean | null> => null,
};

void mock.module("react-native", () => ({
  NativeModules: {
    PepPatientFiles: {
      chooseInput: () => patientFilePicker.choose(),
      chooseKnowledgeInput: () => patientFilePicker.choose(),
      saveOutput: () => patientFilePicker.save(),
      cancel: () => undefined,
    },
    PepHubPlatform: {
      cookieEpoch: () => 0,
      newRequestId: () => crypto.randomUUID(),
    },
    PepSnapshotFiles: {
      choose: (origin: string, artifact: string | null, deadline: number) =>
        snapshotSelectors.get(origin)?.(artifact, deadline),
      cancelTransfers: () => true,
    },
  },
}));
