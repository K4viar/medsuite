import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "risco-de-embolia-paradoxal-rope",
  name: "Escore RoPE",
  category: "neurology-stroke-coma",
  description: "Risco de Embolia Paradoxal para estimar causalidade de PFO em AVC criptogênico",
  version: "1.1.1",
  references: [
    "Kent DM, Ruthazer R, Weimar C, et al. Neurology. 2013;81(7):619-625. DOI: 10.1212/WNL.0b013e3182a08d59",
    "Kent DM, Saver JL, Kasner SE, et al. PCORI SCOPE Study. Table 1 and Appendix Table 2. DOI: 10.25302/04.2023.RS.SCOPE2019001",
    "Caso V, Turc G, Abdul-Rahim AZ, et al. European Stroke Organisation guideline on PFO after stroke. Eur Stroke J. 2024;9(4):800-834. DOI: 10.1177/23969873241247978",
    "Sociedade Brasileira de AVC. AVC e Forame Oval Patente (orientação ao paciente e investigação etiológica). https://avc.org.br/pacientes/avc-e-forame-oval-patente/",
  ],
  tags: [
    "rope",
    "risco de embolia paradoxal",
    "pfo",
    "forame oval patente",
    "avc criptogênico",
    "pascal",
    "whitebook",
  ],
};
