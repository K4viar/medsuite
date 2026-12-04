import { QueryClient } from "@tanstack/react-query";
import { expect, test } from "bun:test";
import { clearPrivateClientState } from "./access-scope";

test("evicts older private queries without evicting queries for a new access epoch", async () => {
  const client = new QueryClient();
  const old = ["private", 2, "patient"] as const;
  const current = ["private", 3, "patient"] as const;
  const next = ["private", 4, "patient"] as const;
  client.setQueryData(old, { name: "Contexto anterior" });
  client.setQueryData(current, { name: "Contexto atual" });

  await clearPrivateClientState(client, 3);
  expect(client.getQueryData(old)).toBeUndefined();
  expect(client.getQueryData(current)).toEqual({ name: "Contexto atual" });

  const revoking = clearPrivateClientState(client);
  client.setQueryData(next, { name: "Contexto posterior" });
  await revoking;
  expect(client.getQueryData(current)).toBeUndefined();
  expect(client.getQueryData(next)).toEqual({ name: "Contexto posterior" });
  client.clear();
});
