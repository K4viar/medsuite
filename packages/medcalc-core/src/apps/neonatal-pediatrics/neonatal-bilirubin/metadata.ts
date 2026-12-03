import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "neonatal-bilirubin",
  name: "Bilirrubina Neonatal",
  category: "neonatal-pediatrics",
  description: "Avaliação AAP/SBP/Bhutani para hiperbilirrubinemia neonatal",
  version: "0.3.1",
  references: [
    "Kemper et al. AAP 2022, tabelas suplementares 1–4. https://doi.org/10.1542/peds.2022-058859",
    "Sociedade Brasileira de Pediatria. Hiperbilirrubinemia indireta no período neonatal. 2021, pp. 19–20. https://www.sbp.com.br/fileadmin/user_upload/23176c-MO_Hiperbilirrubinemia_indireta_periodo_neo.pdf",
    "Bhutani, Johnson e Sivieri. Pediatrics. 1999;103(1):6–14, figura 2. https://doi.org/10.1542/peds.103.1.6",
  ],
  tools: [
    {
      id: "sbp",
      name: "Bilirrubina neonatal — SBP",
      description: "Avaliação de hiperbilirrubinemia neonatal pelo protocolo SBP disponível.",
      tags: ["bilirrubina", "icterícia", "SBP"],
      selection: "sbp",
    },
    {
      id: "aap",
      name: "Bilirrubina neonatal — AAP",
      description: "Avaliação de hiperbilirrubinemia neonatal pelo protocolo AAP disponível.",
      tags: ["bilirrubina", "icterícia", "AAP"],
      selection: "aap",
    },
    {
      id: "bhutani",
      name: "Bilirrubina neonatal — Bhutani",
      description: "Nomograma de risco de Bhutani para bilirrubina neonatal.",
      tags: ["bilirrubina", "icterícia", "Bhutani"],
      selection: "bhutani",
    },
  ],
  tags: ["neonatologia", "bilirrubina", "icterícia", "fototerapia", "exsanguineotransfusão"],
};
