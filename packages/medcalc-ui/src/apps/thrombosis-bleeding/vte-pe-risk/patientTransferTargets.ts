import { fields as pesi } from "@medsuite/medcalc-presentation/forms/gravidade-do-tep-pesi";
import { fields as simplifiedPesi } from "@medsuite/medcalc-presentation/forms/pesi-simplificado-gravidade-do-tep";
import { paduaFields as padua } from "@medsuite/medcalc-presentation/forms/padua";
import { fields as caprini } from "@medsuite/medcalc-presentation/forms/caprini-risco-de-tvp";
import { khoranaFields as khorana } from "@medsuite/medcalc-presentation/forms/khorana-risco-de-tev";

import { fields as revisedGeneva } from "@medsuite/medcalc-presentation/forms/revised-geneva";
export const patientTransferTargets = {
  "gravidade-do-tep-pesi": pesi,
  "pesi-simplificado-gravidade-do-tep": simplifiedPesi,
  padua: padua,
  "caprini-risco-de-tvp": caprini,
  "khorana-risco-de-tev": khorana,
  "revised-geneva": revisedGeneva,
};
