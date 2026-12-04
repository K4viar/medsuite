import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "rodwell-sepse-neonatal",
  name: "Escore de Rodwell (sepse neonatal)",
  category: "neonatal-pediatrics",
  description: "Hematologic Scoring System de Rodwell para triagem auxiliar de sepse neonatal",
  version: "1.1.0",
  references: [
    "Rodwell RL, Leslie AL, Tudehope DI. J Pediatr. 1988;112(5):761-767. DOI: 10.1016/S0022-3476(88)80699-1",
    "Sociedade Brasileira de Pediatria. Sepse neonatal precoce e a abordagem do recém-nascido de risco. 2022.",
    "Anvisa. Critérios Diagnósticos de Infecção Associada à Assistência à Saúde — Neonatologia. 2017.",
    "WHO. Recommendations for management of serious bacterial infections in infants aged 0–59 days. 2024.",
  ],
  tags: [
    "escore de rodwell sepse neonatal",
    "rodwell",
    "hematologic scoring system",
    "sepse neonatal",
    "neonatologia",
    "uso pediátrico",
    "whitebook",
  ],
};
