import { expect, test } from "bun:test";
import { accessScopeAtom, makeClientRuntime } from "../src";
import { createRpcClient } from "../src/rpc";

test("fences pending private responses when changing vaults and scopes atoms per client", async () => {
  const runtime = makeClientRuntime();
  const other = makeClientRuntime();
  try {
    const { authorization, atoms } = runtime;
    authorization.setAccessEndpoint("https://clinic.example", "installation-a");
    authorization.setAccessVault("vault-a");
    authorization.setAccessIdentity("clinician-a");

    const states: Array<ReturnType<typeof authorization.getAccessScope>> = [];
    const unsubscribe = atoms.subscribe(accessScopeAtom, (scope) => states.push(scope));
    const pending = Promise.withResolvers<Response>();
    const rpc = createRpcClient(() => authorization.getAccessScope().endpoint, {
      accessEpoch: authorization.getAccessEpoch,
      fetch: () => pending.promise,
    });
    const request = rpc.api.patients[":id"].$get({ param: { id: "synthetic-patient" } });
    authorization.setAccessVault("vault-b");
    pending.resolve(Response.json({ patient: "synthetic-patient" }));

    await expect(request).rejects.toMatchObject({ status: 409 });
    expect(states).toEqual([
      {
        endpoint: "https://clinic.example",
        environmentId: "installation-a",
        vaultId: "vault-b",
        identity: null,
        epoch: 4,
        blocked: false,
      },
    ]);
    expect(other.atoms.get(accessScopeAtom)).toMatchObject({ epoch: 0, vaultId: null });
    const sessionKey = runtime.queryKeys.session;
    authorization.setAccessEndpoint("https://clinic.example", "installation-b");
    expect(runtime.queryKeys.session).not.toEqual(sessionKey);
    expect(authorization.getAccessScope()).toMatchObject({
      environmentId: "installation-b",
      vaultId: null,
      epoch: 5,
    });
    unsubscribe();
  } finally {
    await runtime.dispose();
    await other.dispose();
  }
});

test("disposal cancels HTTP requests that are still reading a response", async () => {
  const reading = Promise.withResolvers<void>();
  const aborted = Promise.withResolvers<void>();
  const runtime = makeClientRuntime(async (_input, init) => {
    const signal = init?.signal;
    const body = new ReadableStream({
      start(controller) {
        signal?.addEventListener(
          "abort",
          () => {
            controller.error(signal.reason);
            aborted.resolve();
          },
          { once: true },
        );
        reading.resolve();
      },
    });
    return new Response(body, { headers: { "Content-Type": "application/json" } });
  });
  const rpc = createRpcClient("https://clinic.example", runtime.http);
  const request = rpc.api.dashboard.$get().catch((error: unknown) => error);
  await reading.promise;
  await runtime.dispose();

  await aborted.promise;
  expect(await request).toMatchObject({ _tag: "TransportError", status: 409 });
});
