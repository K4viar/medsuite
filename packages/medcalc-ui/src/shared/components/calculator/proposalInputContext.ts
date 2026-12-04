import { createContext, useContext } from "react";
import type { ScoreInputs } from "../../../score-card-model";

export const ProposalInputContext = createContext<{
  calculatorId: string;
  values: ScoreInputs;
} | null>(null);

export function useProposalInputs(calculatorId: string) {
  const proposal = useContext(ProposalInputContext);
  return proposal?.calculatorId === calculatorId ? proposal.values : undefined;
}
