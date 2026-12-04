import { expect, test } from "bun:test";
import { patientFilePicker } from "./native-modules";

let saveCalls = 0;
const { choosePatientFile, chooseKnowledgeFile, savePatientFile } =
  await import("../src/patient-files");
const output = { fileName: "sintetico.txt", mimeType: "text/plain", content: "Dados sintéticos" };
const selection = {
  fileName: "sintetico.txt",
  mimeType: "text/plain",
  sizeBytes: 3,
  contentBase64: "YWJj",
};
const noTimeout = { fileTransferDeadline: () => 0 };

test("cancelled SAF input and output keep the action uncommitted", async () => {
  patientFilePicker.choose = async () => null;
  patientFilePicker.save = async () => null;
  const hub = { ...noTimeout, http: { accessEpoch: () => 1 } };
  expect(await choosePatientFile(hub)).toBeNull();
  expect(await chooseKnowledgeFile(hub)).toBeNull();
  expect(await savePatientFile(hub, output, 1)).toBe(false);
});

test("a picker response from the previous access epoch never reaches the form", async () => {
  let epoch = 1;
  const pending = Promise.withResolvers<unknown>();
  patientFilePicker.choose = () => pending.promise;
  const result = choosePatientFile({ ...noTimeout, http: { accessEpoch: () => epoch } });
  epoch = 2;
  pending.resolve(selection);
  await expect(result).rejects.toThrow("contexto de acesso mudou");
});

test("an export authorized in the previous epoch cannot open a native save dialog", async () => {
  saveCalls = 0;
  patientFilePicker.save = async () => {
    saveCalls++;
    return true;
  };
  await expect(
    savePatientFile({ ...noTimeout, http: { accessEpoch: () => 2 } }, output, 1),
  ).rejects.toThrow("contexto de acesso mudou");
  expect(saveCalls).toBe(0);
});

test("a save completing after access loss does not report success", async () => {
  let epoch: number | null = 3;
  const pending = Promise.withResolvers<boolean | null>();
  patientFilePicker.save = () => pending.promise;
  const result = savePatientFile({ ...noTimeout, http: { accessEpoch: () => epoch } }, output, 3);
  epoch = null;
  pending.resolve(true);
  await expect(result).rejects.toThrow("contexto de acesso mudou");
});

test("valid native selections carry their access epoch and oversized responses are rejected", async () => {
  const hub = { ...noTimeout, http: { accessEpoch: () => 4 } };
  patientFilePicker.choose = async () => selection;
  expect(await choosePatientFile(hub)).toEqual({ ...selection, accessEpoch: 4 });
  patientFilePicker.choose = async () => ({ ...selection, sizeBytes: 10 * 1024 * 1024 + 1 });
  await expect(choosePatientFile(hub)).rejects.toThrow();
});

test("expired or invalid deadlines block native file requests before a picker can open", async () => {
  saveCalls = 0;
  const expired = { http: { accessEpoch: () => 1 }, fileTransferDeadline: () => Date.now() - 1000 };
  await expect(choosePatientFile(expired)).rejects.toThrow("acesso expirou");
  await expect(chooseKnowledgeFile(expired)).rejects.toThrow("acesso expirou");
  await expect(savePatientFile(expired, output, 1)).rejects.toThrow("acesso expirou");
  expect(saveCalls).toBe(0);
  await expect(
    choosePatientFile({ ...expired, fileTransferDeadline: () => Number.NaN }),
  ).rejects.toThrow("acesso expirou");
});
