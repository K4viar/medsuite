import { createNativeVaultClient } from "@medsuite/client-runtime/rpc/native-vault";
import { getActiveApiBaseUrl } from "./client";
import { clientRuntime } from "../../connection/runtime";

export { NativeVaultHttpError } from "@medsuite/client-runtime/rpc/native-vault";
export const nativeVault = createNativeVaultClient(getActiveApiBaseUrl, clientRuntime.http);
