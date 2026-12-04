import { createExportOperations } from "@medsuite/client-runtime/operations";
import { api } from "./client";

export const { exportPatientChart } = createExportOperations(api);
