import type { ClinicalFixture } from "../../../shared/clinical/index";
import type { RoxInput, RoxResult } from "./schema";

export const fixtures: ClinicalFixture<RoxInput, Pick<RoxResult, "rox" | "sfRatio" | "band">>[] = [
  {
    id: "favorable-association",
    label: "ROX 7,6 às 2 horas",
    input: {
      context: "adult-pneumonia-hfnc",
      spo2Percent: 95,
      fio2Percent: 50,
      respiratoryRate: 25,
      timeHours: "2",
    },
    expected: { rox: 7.6, sfRatio: 190, band: "lower-risk" },
  },
  {
    id: "unfavorable-association",
    label: "ROX 2,25 às 6 horas",
    input: {
      context: "adult-pneumonia-hfnc",
      spo2Percent: 90,
      fio2Percent: 100,
      respiratoryRate: 40,
      timeHours: "6",
    },
    expected: { rox: 2.25, sfRatio: 90, band: "higher-risk" },
  },
  {
    id: "indeterminate",
    label: "ROX 3,72 às 6 horas",
    input: {
      context: "adult-pneumonia-hfnc",
      spo2Percent: 93,
      fio2Percent: 100,
      respiratoryRate: 25,
      timeHours: "6",
    },
    expected: { rox: 3.72, sfRatio: 93, band: "indeterminate" },
  },
];
