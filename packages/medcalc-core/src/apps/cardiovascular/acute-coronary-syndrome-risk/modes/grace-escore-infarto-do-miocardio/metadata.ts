import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "grace-escore-infarto-do-miocardio",
  name: "GRACE (Escore Infarto do Miocárdio)",
  category: "cardiovascular",
  description: "Estratifica mortalidade intrahospitalar em síndrome coronariana aguda pelo GRACE",
  version: "1.1.1",
  references: [
    "Granger CB, et al. Arch Intern Med. 2003;163(19):2345-2353. DOI: 10.1001/archinte.163.19.2345",
    "Nicolau JC, et al. Diretriz SBC de angina instável e IAM sem supra de ST 2021. DOI: 10.36660/abc.20210180",
    "ESC Guidelines for the management of acute coronary syndromes. Eur Heart J. 2023;44:3720-3826.",
    "2025 ACC/AHA/ACEP/NAEMSP/SCAI Guideline for the Management of Patients With Acute Coronary Syndromes.",
  ],
  tags: [
    "grace",
    "infarto do miocárdio",
    "síndrome coronariana aguda",
    "sca",
    "mortalidade intrahospitalar",
    "iam",
    "whitebook",
  ],
};
