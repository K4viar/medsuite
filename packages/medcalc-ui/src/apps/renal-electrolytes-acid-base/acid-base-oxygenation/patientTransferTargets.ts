import { getAcidBaseFields } from "@medsuite/medcalc-presentation/forms/acid-base-electrolytes";
import { ACID_BASE_INSTRUMENTS } from "@medsuite/medcalc-core/apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/acid-base-electrolytes/instruments";
import { fields as abg } from "@medsuite/medcalc-presentation/forms/interpretador-de-gasometria-arterial";
import { fields as pf } from "@medsuite/medcalc-presentation/forms/relacao-pao2-fio2-ards";
import { fields as sf } from "@medsuite/medcalc-presentation/forms/spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2";
import { fields as ideal } from "@medsuite/medcalc-presentation/forms/pao2-ideal-pela-idade";
import { bicarbonateReplacementFields as bicarbonate } from "@medsuite/medcalc-presentation/forms/reposicao-de-bicarbonato";
export const patientTransferTargets = {
  ...Object.fromEntries(
    ACID_BASE_INSTRUMENTS.map((instrument) => [
      instrument.id,
      getAcidBaseFields(instrument.selection),
    ]),
  ),
  "interpretador-de-gasometria-arterial": abg,
  "relacao-pao2-fio2-ards": pf,
  "spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2": sf,
  "pao2-ideal-pela-idade": ideal,
  "reposicao-de-bicarbonato": bicarbonate,
};
