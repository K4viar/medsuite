import { propertyBudget } from "../../../quality/property";
import { expect, test } from "bun:test";
import * as fc from "fast-check";
import { createConnectionSupervisor } from "../src/connection/supervisor";
import { createRpcClient } from "../src/rpc";

const budget = propertyBudget(16);
const time = "2026-01-01T00:00:00.000Z";
const handshake = [
  { type: "connection.ready", protocolVersion: 2 },
  { type: "server.status", status: { ok: true, databaseEncrypted: true, time } },
  {
    type: "session.status",
    session: {
      authenticated: true,
      user: {
        id: "018f35a0-1d83-7d2b-aabb-ccddeeff0011",
        name: "Sintético",
        email: "clinical@example.invalid",
        crm: null,
        specialty: null,
        role: "admin",
        hasPin: false,
        pinLocked: false,
        pinAttemptsRemaining: 5,
        createdAt: time,
        updatedAt: time,
      },
    },
  },
];

function connection(scheduler: fc.Scheduler) {
  const sockets: Socket[] = [];
  const statuses: string[] = [];
  const events: string[] = [];
  const requests: AbortSignal[] = [];
  class Socket extends EventTarget {
    static readonly OPEN = 1;
    readyState = Socket.OPEN;
    sent: string[] = [];
    constructor() {
      super();
      sockets.push(this);
    }
    send(message: string) {
      this.sent.push(message);
    }
    close() {
      this.readyState = 2;
    }
    receive(frame: unknown) {
      this.dispatchEvent(new MessageEvent("message", { data: JSON.stringify(frame) }));
    }
    drop() {
      this.readyState = 3;
      this.dispatchEvent(new Event("close"));
    }
  }
  const supervisor = createConnectionSupervisor({
    profile: {
      id: "fixture",
      endpointId: "fixture",
      environmentId: "fixture",
      label: "Sintético",
      httpBaseUrl: "https://fixture.example.invalid",
      wsBaseUrl: "wss://fixture.example.invalid",
    },
    webSocketCtor: Socket,
    reconnectBaseMs: 0,
    onStatus: (status) => statuses.push(status),
    onEvent: (event) => events.push(event.type),
    http: {
      fetch: (_, init) => {
        if (!init?.signal) throw new Error("Ticket RPC requires a signal");
        requests.push(init.signal);
        return scheduler.schedule(
          Promise.resolve(Response.json({ ticket: "A".repeat(43), expiresAt: time })),
          "ticket",
        );
      },
    },
  });
  const snapshot = () => [
    requests.length,
    sockets.length,
    statuses.length,
    events.length,
    supervisor.getStatus(),
  ];
  return { sockets, statuses, supervisor, snapshot };
}

test("a replacement socket owns the handshake and queued frames cannot revive revoked access", async () => {
  await fc.assert(
    fc.asyncProperty(fc.scheduler(), async (scheduler) => {
      const { sockets, supervisor, snapshot } = connection(scheduler);
      const schedule = (label: string, action: () => void) =>
        scheduler.schedule(Promise.resolve(), label).then(action);
      try {
        supervisor.start();
        await scheduler.waitIdle();
        const old = sockets[0]!;
        old.drop();
        await Bun.sleep(2);
        await scheduler.waitIdle();
        const current = sockets[1]!;
        expect(current).toBeDefined();
        const stale = () => {
          const before = snapshot();
          old.dispatchEvent(new Event("open"));
          old.receive({ type: "connection.error", message: "login" });
          old.drop();
          expect(snapshot()).toEqual(before);
        };
        await scheduler.waitFor(
          Promise.all([
            schedule("stale socket", stale),
            schedule("open", () => current.dispatchEvent(new Event("open"))),
            ...handshake.map((frame) => schedule(frame.type, () => current.receive(frame))),
          ]),
        );
        expect(supervisor.getStatus()).toBe("connected");
        expect(current.sent).toContain(
          JSON.stringify({ type: "connection.hello", protocolVersion: 2 }),
        );
        current.receive({ type: "connection.error", message: "login" });
        expect(supervisor.getStatus()).toBe("auth-error");
        const denied = snapshot();
        await scheduler.waitFor(
          Promise.all([
            schedule("queued server frame", () => current.receive(handshake[1])),
            schedule("close acknowledged", () => current.drop()),
            schedule("old callback", stale),
          ]),
        );
        await Bun.sleep(2);
        expect(snapshot()).toEqual(denied);
      } finally {
        supervisor.stop();
      }
    }),
    budget,
  );
});

test("stop freezes callbacks across ticket, handshake and reconnect races", async () => {
  await fc.assert(
    fc.asyncProperty(fc.scheduler(), fc.boolean(), async (scheduler, hasSocket) => {
      const { supervisor, sockets, snapshot } = connection(scheduler);
      try {
        supervisor.start();
        if (hasSocket) await scheduler.waitIdle();
        const socket = sockets[0];
        const stop = scheduler.schedule(Promise.resolve(), "stop").then(() => {
          supervisor.stop();
          return snapshot();
        });
        const callbacks = handshake.map((frame) =>
          scheduler.schedule(Promise.resolve(), frame.type).then(() => socket?.receive(frame)),
        );
        callbacks.push(
          scheduler.schedule(Promise.resolve(), "disconnect").then(() => socket?.drop()),
        );
        const [stopped] = await scheduler.waitFor(Promise.all([stop, ...callbacks]));
        await Bun.sleep(2);
        await scheduler.waitIdle();
        expect(supervisor.getStatus()).toBe("offline");
        expect(snapshot()).toEqual(stopped);
      } finally {
        supervisor.stop();
      }
    }),
    budget,
  );
});

test("private RPC responses are bound to the requesting access epoch across reordered replies", async () => {
  await fc.assert(
    fc.asyncProperty(fc.scheduler(), fc.integer({ min: 2, max: 6 }), async (scheduler, count) => {
      let epoch = 0;
      const client = createRpcClient("https://fixture.example.invalid", {
        accessEpoch: () => epoch,
        fetch: (url) => {
          const pathname = new URL(url instanceof Request ? url.url : url).pathname;
          const id = pathname.split("/").at(-1)!;
          return scheduler.schedule(Promise.resolve(Response.json({ id })), id);
        },
      });
      const requests = Array.from({ length: count }, (_, index) => {
        epoch++;
        const id = "synthetic-" + index;
        return client.api.patients[":id"].$get({ param: { id } });
      });
      const results = await scheduler.waitFor(Promise.allSettled(requests));
      for (const result of results.slice(0, -1)) {
        expect(result).toMatchObject({ status: "rejected", reason: { status: 409 } });
      }
      expect(results.at(-1)).toEqual({
        status: "fulfilled",
        value: { id: "synthetic-" + (count - 1) },
      });
    }),
    budget,
  );
});
