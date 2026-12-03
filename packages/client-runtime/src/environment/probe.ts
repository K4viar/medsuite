import { Effect } from "effect";
import type { Fetch } from "../rpc/http";

const unavailable = () => new Error("Servidor indisponível neste endereço.");

export function probeEndpoint(endpoint: string, fetchImpl: Fetch) {
  return Effect.tryPromise({
    try: async (signal) => {
      const url = new URL("/healthz", endpoint);
      if (!["http:", "https:"].includes(url.protocol) || url.username || url.password)
        throw unavailable();
      const response = await fetchImpl(url, {
        cache: "no-store",
        credentials: "omit",
        redirect: "error",
        signal,
      });
      if (!response.ok) throw unavailable();
    },
    catch: unavailable,
  }).pipe(
    Effect.timeoutOrElse({ duration: "8 seconds", orElse: () => Effect.fail(unavailable()) }),
  );
}
