import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "new-ballard-score",
  name: "New Ballard Score",
  category: "neonatal-pediatrics",
  description:
    "Estima idade gestacional de 20 a 44 semanas pela maturidade neuromuscular e física.",
  version: "1.0.0",
  references: [
    "Ballard JL et al. J Pediatr. 1991;119(3):417–423.",
    "Jeanne L. Ballard. New Ballard Score: Frequently Asked Questions.",
    "SES-SP. Manual de Neonatologia.",
  ],
  tags: ["Ballard", "New Ballard", "idade gestacional", "maturidade neonatal", "prematuridade"],
};
