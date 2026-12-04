import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "pediatric-fluids",
  name: "Fluidos pediátricos",
  category: "neonatal-pediatrics",
  description: "Estimativas brutas 4-2-1/Holliday-Segar, alíquota por peso e déficit hídrico",
  version: "1.1.1",
  references: [
    "Holliday MA, Segar WE. Pediatrics. 1957;19(5):823-832. DOI: 10.1542/peds.19.5.823",
    "Sociedade Brasileira de Pediatria. Fluidoterapia em Pediatria. PRONAP. 2025;27(1).",
    "AAP Clinical Practice Guideline: Maintenance Intravenous Fluids in Children. Pediatrics. 2018;142(6):e20183083. DOI: 10.1542/peds.2018-3083",
    "NICE. Intravenous fluid therapy in children and young people in hospital (NG29). Recommendations, updated 2020.",
    "ANZCOR Guideline 12.2: Paediatric Advanced Life Support. 2026.",
    "Surviving Sepsis Campaign. Pediatric sepsis and septic shock guidelines. 2026.",
  ],
  tags: [
    "pediatria",
    "fluidos",
    "hidratação pediátrica",
    "manutenção",
    "bolus",
    "holliday-segar",
    "4-2-1",
  ],
};
