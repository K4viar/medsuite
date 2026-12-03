---
name: verify-audit-order
description: Check same-timestamp commits and request retries when changing the signed vault history, appointment write path, or audit feed.
---

# Verify signed audit order

Run `bun test formal/invariants/audit-order.test.ts` from the repository root with the pinned Bun runtime (`.bun-version`). Both CI jobs run this model in `bun run test`.

Each acknowledged appointment must appear once in the audit feed, newest commit first. Every event on the hub device must link to its immediate predecessor. A wrong predecessor can prevent the next appointment from saving.

The model records successful writes in request order. A repeated request keeps its first appointment ID and its original position. Each trace uses a new temporary SQLite vault, an authenticated administrator, and the real HTTP endpoints. Three writes share one timestamp. The six traces cover every relative order of their event UUIDs, then retry the first request. Each response checks the listing and its hash links. The bound covers one device and serialized commits. Multi-device import, restore, and crash recovery need their own checks.

## Follow a failure

At revision `af646c2`, `NativeAgenda.create` and `ClinicalContext.replay` handle appointment creation and retry in `packages/server-runtime/src/native-clinical/`. `UnlockedVault.append` in `packages/vault-store/src/vault.ts` links each write to the device head. `UnlockedVault.visitFacts` traverses committed facts for `NativeAdministration.audit`. The model observes these paths through `POST /api/appointments` and `GET /api/audit-events`.

The test name gives the UUID ranks in commit order. For `213`, write 2 then 1 in the same millisecond. The feed must start with 1. Write 3 and its predecessor must be 1. Replay the first request and the feed must still start with 3.

On a scratch change, restore the pre-`e6fd464` descending timestamp and ID ordering in the audit reader. Five schedules report the wrong order. Applying that rule to device-head selection instead makes the third write return 503 in schedules 213, 312, and 321. Discard the scratch change and rerun.

If the clock or UUID checks fail, inspect the fixture inputs first. If the inputs match, trace the failing request through the reader or writer above. When the ordering contract changes, update the model and its expected public behavior together. Advance the reviewed revision after comparing those paths with the model.
