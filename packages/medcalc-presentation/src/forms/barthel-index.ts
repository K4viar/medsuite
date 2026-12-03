import { questionnaireParser } from "@medsuite/medcalc-presentation";
import { barthelIndexInputSchema } from "@medsuite/medcalc-core/apps/functional-palliative/functional-performance-status/modes/barthel-index/schema";

export const parseInput = questionnaireParser(barthelIndexInputSchema);
