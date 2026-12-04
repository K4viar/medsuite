---
name: verify-calculator-preferences
description: Check cross-tab favorites, recent calculators, and recovery after browser storage failures when changing the MedCalc preference store.
---

# Verify calculator preferences

Run `bun test packages/medcalc-ui/src/shared/lib/calculatorPreferences.test.ts` with the pinned Bun runtime (`.bun-version`) and Chromium. Both CI jobs run this suite. It mounts the public React hook and calls the exported preference actions with synthetic calculator keys.

## Check the write order

Each of two tabs favorites a different calculator. The model covers both choices of first writer. The second tab acts either before or after its screen observes the first commit. Both favorites must survive reload. Another case pauses the first renderer at its browser storage write on an HTTP origin and lets the second renderer act. It checks both screens after reload and accepts either commit order.

The reference MedCalc fix `d7f71cb8` stopped building updates from a stale displayed snapshot. Its predecessor lost the first favorite in both delayed-notification schedules. In this repository, `94dba33` still lost an update when the two read/modify/write operations overlapped. Run the same suite with `-t 'overlapping favorites'` to replay that schedule. The old localStorage implementation retained only the first tab's selection. The IndexedDB implementation retains both.

## Check retries and resets

In `packages/medcalc-ui/src/shared/lib/calculatorPreferences.ts`, `update` applies pending actions to the local view. `synchronize` reads, edits, and writes the canonical IndexedDB record in one transaction. It removes pending actions on commit. A broadcast asks subscribers to read the canonical record again. On initial use, the store imports existing valid preferences from the `medcalc-tools` localStorage key. An active client can recognize removal of its localStorage reset marker. Clearing browser site data removes both stores. A raw localStorage-only clear with all clients unloaded leaves the IndexedDB record available on the next launch.

Abort a write transaction in one tab and let its peer save a different favorite. After storage recovers, the next action must persist both edits. The suite also checks a rejected database open, two mounted subscribers, remount, clear, unknown destinations, and the one-time import. Edits that only exist in memory require a successful write before the tab closes.

The review compared the old read and write paths at `94dba33` with the transaction introduced alongside this skill. The bounds are two tabs, two known destinations, and one interrupted writer. When the storage contract changes, rerun the browser suite and replay the affected schedule before updating the review revision.
