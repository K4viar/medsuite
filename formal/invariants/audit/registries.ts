import { createRequire } from "node:module";
import { resolve, join } from "node:path";
import { readFileSync, writeFileSync, readdirSync } from "node:fs";
import { pathToFileURL } from "node:url";
import assert from "node:assert/strict";

const [repo, out] = process.argv.slice(2);
const load = (name: string) => import(pathToFileURL(resolve(repo, name)).href);
const { clinicalRecordDefinitions } = await load("packages/clinical-facts/src/record.ts");
const { roleHasPermission } = await load("packages/contracts/src/permissions.ts");
const { listProtocols, getProtocol, evaluateProtocol } = await load(
  "packages/rx-protocols/src/index.ts",
);
const { prepareClinicalEvidence } = await load(
  "packages/medcalc-core/scripts/clinicalEvidence.mjs",
);
const requireFromRepo = createRequire(join(repo, "package.json"));
const { Effect } = await import(pathToFileURL(requireFromRepo.resolve("effect")).href);
const definitions = Object.entries(clinicalRecordDefinitions).map(
  ([kind, { events, permission, allowsTombstone, patientLink, strict }]) => ({
    kind,
    events,
    permission,
    allowsTombstone,
    patientLink,
    strict,
  }),
);
const owners = new Map<string, string[]>();
for (const d of definitions)
  for (const e of d.events) owners.set(e, [...(owners.get(e) ?? []), d.kind]);
const overlaps = [...owners].filter(([, kinds]) => kinds.length > 1);
const permissions = [
  "records:read",
  "patients:write",
  "clinical:write",
  "audit:read",
  "settings:read",
  "settings:manage",
  "users:manage",
];
const grants = Object.fromEntries(
  ["admin", "clinician", "viewer"].map((role) => [
    role,
    permissions.filter((p) => roleHasPermission(role, p)),
  ]),
);
const protocols = listProtocols();
const patient = {
  patientId: "patient",
  encounterId: "encounter",
  ageYears: 40,
  sex: "female",
  pregnant: false,
  lactating: false,
  activeAllergies: [],
  activeMedications: [],
  unstableCreatinine: false,
  kidneyReplacementTherapy: false,
};
for (const protocol of protocols) assert.equal(getProtocol(protocol.protocolId), protocol);
const referenceIds = await Array.fromAsync(
  protocols.filter((protocol) => !protocol.issuanceEligible),
  async (protocol) => {
    const result = await Effect.runPromise(
      evaluateProtocol({ protocolId: protocol.protocolId, patient }),
    );
    assert.ok(
      result.blocked &&
        result.approvalRequired &&
        result.medications.length === 0 &&
        result.alerts.some(
          (a) => a.severity === "blocking" && a.code === "catalog_issuance_blocked",
        ),
    );
    return protocol.protocolId;
  },
);
const { html, files, config } = prepareClinicalEvidence({
  rootDir: repo,
  reportPath: resolve(out, "calculator-evidence.json"),
});
const published = join(repo, "packages/medcalc-core/lean-engine");
const outputs = [
  [config.evidenceDocument, html],
  ["app.json", JSON.stringify(config)],
  ...files.map(({ file, json }) => [file, json]),
];
const matched = outputs
  .filter(([file, contents]) => readFileSync(join(published, file)).equals(Buffer.from(contents)))
  .map(([file]) => file);
const publishedNames = readdirSync(published, { recursive: true, withFileTypes: true }).filter(
  (e) => e.isFile(),
);
assert.equal(matched.length, outputs.length);
assert.equal(publishedNames.length, matched.length);
writeFileSync(
  join(out, "registries.json"),
  JSON.stringify(
    { definitions, overlaps, grants, protocols: protocols.length, referenceIds, matched },
    null,
    2,
  ),
);
console.log(
  JSON.stringify(
    {
      recordKinds: definitions.length,
      eventTags: owners.size,
      overlaps,
      grants,
      protocols: protocols.length,
      lockedReferenceProtocols: referenceIds.length,
      matchedPublicAssets: matched.length,
    },
    null,
    2,
  ),
);
