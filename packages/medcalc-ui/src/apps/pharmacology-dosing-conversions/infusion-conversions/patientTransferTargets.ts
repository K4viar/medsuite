import { weightField as conversionWeight } from "@medsuite/medcalc-presentation/forms/conversao-entre-mcg-kg-min-e-ml-h";
import { weightField as pediatricWeight } from "@medsuite/medcalc-presentation/forms/infusao-bi-mg-kg-hour";

export const patientTransferTargets = {
  "conversao-entre-mcg-kg-min-e-ml-h": [conversionWeight],
  "infusao-bi-mg-kg-hour": [pediatricWeight],
};
