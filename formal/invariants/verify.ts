import { type ApprovalTrace, verifyHumanApproval } from "./inv-01-human-approval";
import { type ScribeMerge, verifyManualPrecedence } from "./inv-02-manual-precedence";
import {
  type LiveScoreEvaluate,
  type ScoreEvaluate,
  verifyTriStateMissing,
} from "./inv-03-tristate-missing";
import { type ZdrWrap, verifyCloudZdrDeidentification } from "./inv-04-cloud-zdr-deid";
import { type LiveRxEvaluate, type RxEvaluate, verifyRxBlocking } from "./inv-05-rx-blocking";

import type { checkBoundaries } from "./check";
import { withLiveInvariantAdapters } from "./live-adapters";

export {
  verifyHumanApproval,
  verifyManualPrecedence,
  verifyTriStateMissing,
  verifyCloudZdrDeidentification,
  verifyRxBlocking,
};
export type { ApprovalTrace, ScribeMerge, ScoreEvaluate, ZdrWrap, RxEvaluate };

export type LiveInvariantAdapters = {
  checkBoundaries?: typeof checkBoundaries;
  liveScoreEvaluate?: LiveScoreEvaluate;
  liveRxEvaluate?: LiveRxEvaluate;
  approvalTrace?: ApprovalTrace;
  scribeMerge?: ScribeMerge;
  scoreEvaluate?: ScoreEvaluate;
  zdrWrap?: ZdrWrap;
  rxEvaluate?: RxEvaluate;
};

export async function verifyAllInvariants(adapters: LiveInvariantAdapters = {}) {
  return [
    await verifyHumanApproval({
      ...(adapters.approvalTrace && { approvalTrace: adapters.approvalTrace }),
      ...(adapters.checkBoundaries && { scanBoundaries: adapters.checkBoundaries }),
    }),
    await verifyManualPrecedence(adapters.scribeMerge),
    await verifyTriStateMissing(adapters.scoreEvaluate, adapters.liveScoreEvaluate),
    await verifyCloudZdrDeidentification(adapters.zdrWrap),
    await verifyRxBlocking(adapters.rxEvaluate, adapters.liveRxEvaluate),
  ];
}

if (import.meta.main) {
  const results = await withLiveInvariantAdapters(verifyAllInvariants);
  for (const { id, counts, counterexamples } of results) {
    const bounds = Object.entries(counts)
      .map(([name, count]) => `${name}=${count}`)
      .join(", ");
    console.log(
      `${id} ${counterexamples.length === 0 ? "PASS" : "FAIL"} (${bounds}, counterexamples=${counterexamples.length})`,
    );
    for (const counterexample of counterexamples) console.error(JSON.stringify(counterexample));
  }
  process.exitCode = results.some((result) => result.counterexamples.length > 0) ? 1 : 0;
}
