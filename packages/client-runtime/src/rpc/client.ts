import type { Fetch, RunHttpEffect } from "./http";
import { requestJson } from "./http";
import type { RpcBaseUrl, RpcClientNode, RpcMethod, RpcRequestInput } from "./protocol";
import { captureOperationAccess, type AccessEpoch } from "../authorization/request-access";

export interface ClientHttpOptions {
  fetch?: Fetch;
  accessEpoch?: AccessEpoch;
  run?: RunHttpEffect;
}

const methods = new Set<string>(["$get", "$post", "$patch", "$delete", "$put"]);

function isRpcMethod(property: string): property is RpcMethod {
  return methods.has(property);
}

export function createRpcClient(
  baseUrl: RpcBaseUrl,
  options: ClientHttpOptions = {},
): RpcClientNode {
  return createNode(baseUrl, [], options);
}

function createNode(
  baseUrl: RpcBaseUrl,
  segments: string[],
  options: ClientHttpOptions,
): RpcClientNode {
  // eslint-disable-next-line @typescript-eslint/no-unsafe-type-assertion -- The proxy builds the recursive RPC surface and validates method names before dispatch.
  return new Proxy({} as RpcClientNode, {
    get(_target, property) {
      if (typeof property !== "string") {
        return undefined;
      }

      if (isRpcMethod(property)) {
        return async (input?: RpcRequestInput) => {
          const path = segments.join("/");
          const endpointResponse =
            (property === "$get" && path === "api/environment") ||
            (property === "$post" &&
              (path === "api/auth/lock-session" || path === "api/auth/sign-out"));
          const scope = captureOperationAccess(
            baseUrl,
            options.accessEpoch,
            undefined,
            endpointResponse ? "endpoint" : "access",
          );
          return scope.run(() =>
            requestJson(
              scope.base,
              segments,
              property,
              input,
              options.fetch,
              undefined,
              options.run,
            ),
          );
        };
      }

      return createNode(baseUrl, [...segments, property], options);
    },
  });
}
