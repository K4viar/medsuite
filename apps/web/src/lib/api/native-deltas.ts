import { createVaultDeltaOperations } from "@medsuite/client-runtime/operations";
import { clientRuntime } from "../../connection/runtime";
import { getActiveApiBaseUrl } from "./client";

export const nativeDeltas = createVaultDeltaOperations(getActiveApiBaseUrl, clientRuntime.http);
