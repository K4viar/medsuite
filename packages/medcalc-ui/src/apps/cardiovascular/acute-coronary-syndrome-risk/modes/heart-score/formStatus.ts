import { SCORE_GROUPS } from "./content";
import type { HeartScoreDraft } from "./draft";

export function heartReviewItems(draft: HeartScoreDraft) {
  return SCORE_GROUPS.filter((group) => draft[group.key] === null).map((group) => ({
    controlId: `heart-${group.key}`,
    label: group.title,
    kind: "missing" as const,
  }));
}
