import { questionnaireParser } from "@medsuite/medcalc-presentation";
import { gad7InputSchema } from "@medsuite/medcalc-core/apps/habits-screening-prevention/gad-7/schema";

export const parseInput = questionnaireParser(gad7InputSchema, ["functionalImpact"]);
