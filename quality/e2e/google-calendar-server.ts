import { parseArgs } from "node:util";
import { startNativeApplication } from "../../apps/server/src/server";
import { startFakeGoogleCalendar } from "../fixtures/google-calendar";

const { values } = parseArgs({
  args: process.argv.slice(2),
  options: {
    port: { type: "string" },
    vault: { type: "string" },
    "web-origin": { type: "string" },
    "no-open": { type: "boolean" },
  },
});
if (!values.port || !values.vault || !values["web-origin"])
  throw new Error("Missing fixture settings");
const date = new Intl.DateTimeFormat("sv-SE", {
  timeZone: "America/Sao_Paulo",
  dateStyle: "short",
}).format(new Date(Date.now() + 86_400_000));
const fake = startFakeGoogleCalendar(date);
const app = await startNativeApplication({
  vaultPath: values.vault,
  port: Number(values.port),
  webOrigin: values["web-origin"],
  googleCalendar: fake.options(
    "http://127.0.0.1:" + values.port + "/api/integrations/google-calendar/callback",
  ),
});
const close = async () => {
  await app.shutdown();
  await fake.close();
};
process.once("SIGINT", () => void close());
process.once("SIGTERM", () => void close());
process.stdout.write(
  JSON.stringify({
    type: "native-server.ready",
    origin: app.url,
    port: app.port,
    scope: "native-clinical",
    runtime: Bun.version,
  }) + "\n",
);
