import { expect, test } from "bun:test";
import { createRpcClient } from "../rpc/client";
import { createPatientOperations } from "./patients";

const initialBase = "http://clinic.test";
const time = "2026-11-24T12:00:00.000Z";
const patient = {
  id: "a164166e-02fa-40cc-b439-b2ae615eb806",
  fullName: "Paciente Sintética",
  documentId: "93541134780",
  dateOfBirth: "1980-01-01",
  sexGender: "female",
  phone: "",
  email: "",
  address: "",
  notes: "",
  createdAt: time,
  updatedAt: time,
  revision: {
    factId: "21d2df41-b2f7-464e-9ae7-73a6d3a3a2a4",
    head: "a".repeat(43),
    version: 1,
  },
};

function correction(change?: "endpoint" | "epoch") {
  const requests: Array<{ url: string; method?: string; body: unknown }> = [];
  let base = initialBase;
  let epoch = 0;
  let readFinished = false;
  const baseUrl = () => base;
  const accessEpoch = () => {
    if (change && readFinished) {
      readFinished = false;
      queueMicrotask(() => {
        if (change === "endpoint") base = "http://other-clinic.test";
        else epoch++;
      });
    }
    return epoch;
  };
  const rpc = createRpcClient(baseUrl, {
    accessEpoch,
    fetch: async (url, init) => {
      requests.push({
        url: typeof url === "string" ? url : url instanceof URL ? url.href : url.url,
        ...(init?.method && { method: init.method }),
        body: typeof init?.body === "string" ? JSON.parse(init.body) : null,
      });
      if (init?.method === "GET") readFinished = true;
      return Response.json({ patient });
    },
  });
  const operations = createPatientOperations(rpc, {
    baseUrl,
    accessEpoch,
    newRequestId: () => "cc29a2f8-4722-43d4-93c7-be74204cff34",
  });
  const result = operations.updatePatient(patient.id, {
    expectedUpdatedAt: time,
    fullName: "Paciente Sintética Corrigida",
  });
  return { requests, result };
}

const patientUrl = initialBase + "/api/patients/" + patient.id;

test("uses the read revision to correct a patient in the same context", async () => {
  const { result, requests } = correction();
  await expect(result).resolves.toMatchObject({ patient: { id: patient.id } });
  expect(requests).toEqual([
    { url: patientUrl, method: "GET", body: null },
    {
      url: patientUrl,
      method: "PATCH",
      body: expect.objectContaining({
        expectedRevision: patient.revision,
        demographics: expect.objectContaining({ fullName: "Paciente Sintética Corrigida" }),
      }),
    },
  ]);
});

test.each(["endpoint", "epoch"] as const)(
  "refuses a patient correction if the %s changes after the read",
  async (change) => {
    const { result, requests } = correction(change);
    await expect(result).rejects.toMatchObject({ status: 409 });
    expect(requests).toEqual([{ url: patientUrl, method: "GET", body: null }]);
  },
);
