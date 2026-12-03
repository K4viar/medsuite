import type { SampsonInput } from "./schema";

// Sampson et al. (2020), Equation 2 and Conclusions, evaluated for CT 250 and HDL-C 45.
export const triglycerideCases = [
  [{ totalCholesterolMgDl: 250, hdlMgDl: 45, triglyceridesMgDl: 799 }, 77.7, true],
  [{ totalCholesterolMgDl: 250, hdlMgDl: 45, triglyceridesMgDl: 800 }, 77.59, true],
  [{ totalCholesterolMgDl: 250, hdlMgDl: 45, triglyceridesMgDl: 801 }, null, false],
  [{ totalCholesterolMgDl: 100, hdlMgDl: 90, triglyceridesMgDl: 100 }, null, true],
] satisfies [SampsonInput, number | null, boolean][];
