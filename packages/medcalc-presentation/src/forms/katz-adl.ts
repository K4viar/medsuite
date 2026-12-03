import { questionnaireParser } from "@medsuite/medcalc-presentation";
import { katzAdlInputSchema } from "@medsuite/medcalc-core/apps/functional-palliative/functional-performance-status/modes/katz-adl/schema";

export const parseInput = questionnaireParser(katzAdlInputSchema);
