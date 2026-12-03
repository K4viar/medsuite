import type { TransferField } from "./patientInputs";

export interface PatientTransfer {
  suite: string;
  target: string;
  caseId: string;
  source: string;
  inputs: readonly TransferField[];
}

export interface PatientTransferReceipt {
  sourceLabel: string;
  appliedFields: readonly { label: string; displayValue: string }[];
}

type Destination = Pick<PatientTransfer, "suite" | "target" | "caseId">;

function matchesDestination(request: PatientTransfer, destination: Destination) {
  return (
    request.suite === destination.suite &&
    request.target === destination.target &&
    request.caseId === destination.caseId
  );
}

export function createPatientTransferStore() {
  let pending: PatientTransfer | null = null;
  function cancel() {
    pending = null;
  }
  function consume(destination: Destination) {
    const request = pending;
    cancel();
    return request && matchesDestination(request, destination) ? request : null;
  }
  async function navigate(request: PatientTransfer, onNavigate: () => Promise<boolean>) {
    const transfer = {
      ...request,
      inputs: request.inputs.map(({ name, input }) => ({ name, input: { ...input } })),
    };
    pending = transfer;
    try {
      if (await onNavigate()) return true;
    } catch {
      if (pending === transfer) cancel();
      return false;
    }
    if (pending === transfer) cancel();
    return false;
  }
  return { cancel, consume, navigate };
}
