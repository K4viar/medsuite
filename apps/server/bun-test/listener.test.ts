import { afterEach, describe, expect, test } from "bun:test";
import { upgradeWebSocket } from "@hono/bun";
import { Hono } from "hono";
import type { WSContext } from "hono/ws";
import { startBunListener } from "../src/bun-listener";

const listeners: Awaited<ReturnType<typeof startBunListener>>[] = [];
afterEach(async () => {
  await Promise.all(
    listeners.splice(0).map((listener) => listener.shutdown().catch(() => undefined)),
  );
});

describe("Bun native transport", () => {
  test("serves HTTP and preserves an authorization refusal over a real socket", async () => {
    const app = new Hono();
    app.get("/healthz", (c) => c.json({ ok: true, clinicalStorage: false }));
    app.get("/protected", (c) => c.json({ error: "Autenticação obrigatória" }, 401));
    const listener = await startBunListener({
      app,
      hostname: "127.0.0.1",
      port: 0,
      closeWebSockets: async () => {},
      dispose: async () => {},
    });
    listeners.push(listener);
    expect(await (await fetch(`${listener.url}/healthz`)).json()).toEqual({
      ok: true,
      clinicalStorage: false,
    });
    expect((await fetch(`${listener.url}/protected`)).status).toBe(401);
    expect((await fetch(`${listener.url}/missing`)).status).toBe(404);
  });

  test("upgrades WebSockets, drains them before disposal and stops idempotently", async () => {
    const app = new Hono();
    let socket: WSContext | undefined;
    const received = Promise.withResolvers<string>();
    app.get(
      "/ws",
      upgradeWebSocket(() => ({
        onOpen: (_event, ws) => {
          socket = ws;
        },
        onMessage: (event, ws) => {
          if (typeof event.data !== "string") throw new Error("Expected a text WebSocket frame");
          ws.send(event.data);
        },
      })),
    );
    const order: string[] = [];
    const listener = await startBunListener({
      app,
      hostname: "127.0.0.1",
      port: 0,
      closeWebSockets: async () => {
        order.push("close");
        socket?.close(1001, "Server shutting down");
      },
      dispose: async () => {
        order.push("dispose");
      },
    });
    listeners.push(listener);
    const client = new WebSocket(listener.url.replace("http:", "ws:") + "/ws");
    client.addEventListener("open", () => client.send("native round trip"), { once: true });
    client.addEventListener("message", (event) => received.resolve(String(event.data)), {
      once: true,
    });
    client.addEventListener(
      "error",
      () => received.reject(new Error("WebSocket connection failed")),
      { once: true },
    );
    expect(await received.promise).toBe("native round trip");
    const closed = new Promise<CloseEvent>((resolve) => {
      client.addEventListener("close", resolve, { once: true });
    });
    const first = listener.shutdown();
    expect(listener.shutdown()).toBe(first);
    const event = await closed;
    expect(event.code).toBe(1001);
    expect(event.reason).toBe("Server shutting down");
    await first;
    expect(order).toEqual(["close", "dispose"]);
    await expect(fetch(`${listener.url}/healthz`)).rejects.toThrow();
  });

  test("bind failure disposes the acquired runtime without closing another listener", async () => {
    const app = new Hono();
    app.get("/", (c) => c.text("owned"));
    const first = await startBunListener({
      app,
      hostname: "127.0.0.1",
      port: 0,
      closeWebSockets: async () => {},
      dispose: async () => {},
    });
    listeners.push(first);
    let disposed = 0;
    await expect(
      startBunListener({
        app,
        hostname: "127.0.0.1",
        port: first.port,
        closeWebSockets: async () => {},
        dispose: async () => {
          disposed++;
        },
      }),
    ).rejects.toThrow();
    expect(disposed).toBe(1);
    expect(await (await fetch(first.url)).text()).toBe("owned");
  });

  test("a hung drain is bounded and still disposes the runtime exactly once", async () => {
    let disposed = 0;
    const listener = await startBunListener({
      app: new Hono(),
      hostname: "127.0.0.1",
      port: 0,
      shutdownTimeoutMs: 25,
      closeWebSockets: () => new Promise<void>(() => {}),
      dispose: async () => {
        disposed++;
      },
    });
    listeners.push(listener);
    await expect(listener.shutdown()).rejects.toThrow("Graceful shutdown timed out");
    expect(disposed).toBe(1);
    await expect(listener.shutdown()).rejects.toThrow("Graceful shutdown timed out");
    expect(disposed).toBe(1);
    await expect(fetch(listener.url)).rejects.toThrow();
  });

  test("drain errors cannot skip disposal or keep the HTTP listener alive", async () => {
    let disposed = 0;
    const listener = await startBunListener({
      app: new Hono(),
      hostname: "127.0.0.1",
      port: 0,
      closeWebSockets: async () => {
        throw new Error("synthetic drain failure");
      },
      dispose: async () => {
        disposed++;
      },
    });
    listeners.push(listener);
    await expect(listener.shutdown()).rejects.toThrow("synthetic drain failure");
    expect(disposed).toBe(1);
    await expect(fetch(listener.url)).rejects.toThrow();
  });
});
