import { Effect, Result } from "effect";
import { describe, expect, it } from "bun:test";
import { assertPatientLink } from "../src/rules";
import { requirePatientLink, validateCreatePatientInput } from "../src/validation";

describe("clinical domain validation", () => {
  it("validates patient input through the Effect Schema contract", async () => {
    const patient = await Effect.runPromise(
      validateCreatePatientInput({
        fullName: "Paciente Teste",
        dateOfBirth: "1988-01-02",
        sexGender: "female",
        documentId: "935.411.347-80",
      }),
    );

    expect(patient.phone).toBe("");
    expect(patient.notes).toBe("");
  });

  it("rejects a cross-patient clinical record link", async () => {
    expect(assertPatientLink("patient-a", "patient-b")).toEqual({
      ok: false,
      reason: "PATIENT_MISMATCH",
    });

    const result = await Effect.runPromise(
      Effect.result(requirePatientLink("patient-a", "patient-b")),
    );
    expect(Result.isFailure(result)).toBe(true);
  });
});
