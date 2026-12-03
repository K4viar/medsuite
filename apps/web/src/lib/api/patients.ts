import { createPatientOperations } from "@medsuite/client-runtime/operations";
import { newId } from "@medsuite/shared/ids";
import { getAccessEpoch } from "../access-scope";
import { api, getActiveApiBaseUrl } from "./client";

export const { listPatients, createPatient, getPatient, updatePatient } = createPatientOperations(
  api,
  { baseUrl: getActiveApiBaseUrl, accessEpoch: getAccessEpoch, newRequestId: newId },
);
