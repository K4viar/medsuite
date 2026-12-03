import { Layer, ManagedRuntime } from "effect";
import { AtomRegistry } from "effect/reactivity";
import { ClientAuthorization } from "./authorization/access-scope";
import { makeServerEventConnection } from "./connection/server-events";
import { probeEndpoint } from "./environment/probe";
import { fetchPlatform, type Fetch } from "./rpc/http";
import { createQueryKeys } from "./state/query-keys";
import { makeVoiceCapture } from "./voice-input/capture";

export function makeClientRuntime(fetchImpl: Fetch = fetchPlatform) {
  const runtime = ManagedRuntime.make(
    ClientAuthorization.layer.pipe(Layer.provideMerge(AtomRegistry.layer)),
  );
  const service = runtime.runSync(ClientAuthorization);
  let closing = false;
  const authorization = {
    ...service,
    getAccessEpoch: () => (closing ? null : service.getAccessEpoch()),
  };
  const atoms = runtime.runSync(AtomRegistry.AtomRegistry);
  const queryKeys = createQueryKeys(authorization.getAccessScope);
  const serverEvents = makeServerEventConnection({
    registry: atoms,
    runtime,
    keys: queryKeys,
    revokeAccess: () => authorization.setAccessIdentity(null),
  });
  return {
    authorization,
    atoms,
    http: {
      fetch: fetchImpl,
      run: runtime.runPromise,
      accessEpoch: authorization.getAccessEpoch,
    },
    queryKeys,
    serverEvents,
    makeVoiceCapture: (
      client: Parameters<typeof makeVoiceCapture>[1],
      platform: Parameters<typeof makeVoiceCapture>[2],
    ) => makeVoiceCapture(atoms, client, platform, runtime),
    probeEndpoint: (endpoint: string) => runtime.runPromise(probeEndpoint(endpoint, fetchImpl)),
    dispose() {
      closing = true;
      return runtime.dispose();
    },
  };
}
