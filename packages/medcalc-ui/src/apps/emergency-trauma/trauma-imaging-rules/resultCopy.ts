import { TRAUMA_CHECKS, type TraumaImagingFormInput } from "./form";

export function getTraumaFindingReview(input: TraumaImagingFormInput) {
  return TRAUMA_CHECKS[input.mode].map((item) => ({
    label: item.label,
    value:
      input[item.field] === true
        ? "Presente"
        : input[item.field] === false
          ? "Ausente"
          : "Não avaliado",
  }));
}
