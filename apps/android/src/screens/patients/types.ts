import type { Consultation } from "@medsuite/contracts/consultation";
import type { Patient } from "@medsuite/contracts/patient";
import type { ScreenProps } from "../../navigation";

export type PatientPanelProps = ScreenProps & {
  patient: Patient;
  encounter: Consultation | undefined;
  canWrite: boolean;
};
