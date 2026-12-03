import { questionnaireParser } from "@medsuite/medcalc-presentation";
import { bradenScaleInputSchema } from "@medsuite/medcalc-core/apps/functional-palliative/braden-scale/schema";

export const parseInput = questionnaireParser(bradenScaleInputSchema);
