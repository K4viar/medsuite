import { Schema } from "effect";
import { createHash } from "node:crypto";

export const syntheticCalendar = "agenda-sintetica@example.invalid";
export const fakeAccessToken = "SYNTHETIC_CALENDAR_ACCESS_SECRET_4701";
export const fakeRefreshToken = "SYNTHETIC_CALENDAR_REFRESH_SECRET_4701";
export const fakeCalendarPath =
  "/calendar/v3/calendars/" + encodeURIComponent(syntheticCalendar) + "/events";

export function syntheticBusyEvent(id: string, startsAt: string, endsAt: string) {
  return {
    id,
    start: { dateTime: startsAt },
    end: { dateTime: endsAt },
    summary: "SYNTHETIC_PRIVATE_GOOGLE_SUMMARY",
    description: "SYNTHETIC_PRIVATE_GOOGLE_DESCRIPTION",
  };
}

type FakeRequest = {
  url: URL;
  method: string;
  body: string;
  headers: Headers;
  signal: AbortSignal;
};

export function startFakeGoogleCalendar(date = new Date().toISOString().slice(0, 10)) {
  const requests: FakeRequest[] = [];
  const signals: AbortSignal[] = [];
  const mirrors = new Map<string, Record<string, unknown>>();
  const firstEvent = syntheticBusyEvent("external-first", date + "T13:00:00Z", date + "T14:00:00Z");
  let revision = 0;
  let refreshes = 0;
  let access = fakeAccessToken;
  let rejectsAccess = false;
  let responder:
    ((request: FakeRequest) => Response | Promise<Response | undefined> | undefined) | undefined;
  const server = Bun.serve({
    hostname: "127.0.0.1",
    port: 0,
    async fetch(req) {
      const url = new URL(req.url);
      const request = {
        url,
        method: req.method,
        body: await req.text(),
        headers: req.headers,
        signal: req.signal,
      };
      requests.push(request);
      const override = await responder?.(request);
      if (override) return override;
      if (url.pathname === "/token") {
        const form = new URLSearchParams(request.body);
        if (form.get("grant_type") === "authorization_code") {
          const challenge = createHash("sha256")
            .update(form.get("code_verifier") ?? "")
            .digest("base64url");
          if (form.get("code") !== challenge)
            return Response.json({ error: "invalid_grant" }, { status: 400 });
        } else if (form.get("refresh_token") === fakeRefreshToken) {
          refreshes++;
          rejectsAccess = false;
          access = fakeAccessToken + "-" + refreshes;
        } else return Response.json({ error: "invalid_grant" }, { status: 400 });
        return Response.json({
          access_token: access,
          refresh_token: fakeRefreshToken,
          expires_in: 3600,
        });
      }
      if (url.pathname === "/revoke")
        return new URLSearchParams(request.body).get("token") === fakeRefreshToken
          ? new Response(null, { status: 200 })
          : Response.json({ error: "invalid_token" }, { status: 400 });
      if (req.headers.get("Authorization") !== "Bearer " + access || rejectsAccess)
        return new Response(null, { status: 401 });
      if (url.pathname === "/calendar/v3/users/me/calendarList")
        return Response.json({
          items: [
            {
              id: syntheticCalendar,
              summary: "Agenda sintética",
              primary: true,
              accessRole: "owner",
              timeZone: "America/Sao_Paulo",
            },
          ],
        });
      if (url.pathname === fakeCalendarPath && req.method === "GET")
        return Response.json({
          items: [firstEvent, ...mirrors.values()],
          nextSyncToken: "initial-cursor",
          timeZone: "America/Sao_Paulo",
        });
      if (url.pathname === fakeCalendarPath && req.method === "POST") {
        const body = Schema.decodeUnknownSync(Schema.Record(Schema.String, Schema.Unknown))(
          JSON.parse(request.body),
        );
        if (typeof body.id !== "string" || mirrors.has(body.id))
          return new Response(null, { status: 409 });
        const saved = { ...body, etag: '"fixture-' + ++revision + '"' };
        mirrors.set(body.id, saved);
        return Response.json(saved);
      }
      if (!url.pathname.startsWith(fakeCalendarPath + "/"))
        return new Response(null, { status: 404 });
      const id = decodeURIComponent(url.pathname.slice(fakeCalendarPath.length + 1));
      const event = mirrors.get(id);
      if (!event) return new Response(null, { status: 404 });
      if (req.method === "GET") return Response.json(event);
      if (req.headers.get("if-match") !== event.etag) return new Response(null, { status: 412 });
      if (req.method === "DELETE") {
        mirrors.delete(id);
        return new Response(null, { status: 204 });
      }
      const saved = {
        ...Schema.decodeUnknownSync(Schema.Record(Schema.String, Schema.Unknown))(
          JSON.parse(request.body),
        ),
        id,
        etag: '"fixture-' + ++revision + '"',
      };
      mirrors.set(id, saved);
      return Response.json(saved);
    },
  });
  return {
    requests,
    signals,
    mirrors,
    firstEvent,
    get refreshes() {
      return refreshes;
    },
    rejectAccess: () => {
      rejectsAccess = true;
    },
    respond: (handler: typeof responder) => {
      responder = handler;
    },
    options: (redirectUri: string) => ({
      clientId: "synthetic-google-client",
      clientSecret: "SYNTHETIC_GOOGLE_CLIENT_SECRET",
      redirectUri,
      transport: (url: URL, init: RequestInit) => {
        const expected = url.pathname.startsWith("/calendar/v3/")
          ? "https://www.googleapis.com"
          : "https://oauth2.googleapis.com";
        if (init.signal && url.pathname === fakeCalendarPath) signals.push(init.signal);
        if (url.origin !== expected || init.redirect !== "error")
          throw new Error("Unexpected provider request");
        return fetch(new URL(url.pathname + url.search, server.url), init);
      },
    }),
    close: () => server.stop(true),
  };
}
