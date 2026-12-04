function hasPatientLink(recordPatientId: string, expectedPatientId: string): boolean {
  return recordPatientId === expectedPatientId;
}

export function assertPatientLink(
  recordPatientId: string,
  expectedPatientId: string,
): { ok: true } | { ok: false; reason: "PATIENT_MISMATCH" } {
  if (!hasPatientLink(recordPatientId, expectedPatientId)) {
    return { ok: false, reason: "PATIENT_MISMATCH" };
  }

  return { ok: true };
}
