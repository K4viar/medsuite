import { createVaultBackupOperations } from "@medsuite/client-runtime/operations";
import { clientRuntime } from "../../connection/runtime";
import { getActiveApiBaseUrl } from "./client";

export const nativeBackups = createVaultBackupOperations(getActiveApiBaseUrl, clientRuntime.http);
