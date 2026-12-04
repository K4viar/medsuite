import { Schema } from "effect";
import { expect, it } from "bun:test";
import { createPatientInputSchema, isValidCpf, normalizeCpf } from "../src/clinical/patient";

it("validates, rejects invalid and normalizes Brazilian CPF identifiers at the contract boundary", () => {
  expect(isValidCpf("935.411.347-80")).toBe(true);
  expect(isValidCpf("111.111.111-11")).toBe(false);
  expect(isValidCpf("935.411.347-81")).toBe(false);

  expect(
    Schema.decodeUnknownResult(createPatientInputSchema)({
      fullName: "Paciente Teste",
      dateOfBirth: "1988-01-02",
      sexGender: "female",
      documentId: "111.111.111-11",
      phone: "",
      email: "",
      address: "",
      notes: "",
    })._tag,
  ).toBe("Failure");

  const parsed = Schema.decodeUnknownSync(createPatientInputSchema)({
    fullName: "Paciente Teste",
    dateOfBirth: "1988-01-02",
    sexGender: "female",
    documentId: "935.411.347-80",
  });
  expect(parsed.documentId).toBe("93541134780");
  expect(normalizeCpf("935.411.347-80")).toBe("93541134780");
});
