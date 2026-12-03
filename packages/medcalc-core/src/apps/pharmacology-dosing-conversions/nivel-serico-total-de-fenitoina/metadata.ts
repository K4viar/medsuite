import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "nivel-serico-total-de-fenitoina",
  name: "Nível sérico total de fenitoína",
  category: "pharmacology-dosing-conversions",
  description:
    "Estimativa adulta do total normalizado com triagem para dosagem obrigatória de fenitoína livre",
  version: "1.4.0",
  references: [
    "DailyMed. Phenytoin chewable tablets, prescribing information, §§2.3-2.7. https://www.dailymed.nlm.nih.gov/dailymed/getFile.cfm?setid=31e8a777-75b1-4f48-9682-0bcc3189ad26&type=pdf",
    "StatPearls. Antiepileptic Drug Monitoring. NCBI Bookshelf.",
    "StatPearls. Phenytoin Toxicity. NCBI Bookshelf.",
    "Cheng W, et al. Can J Hosp Pharm. 2016;69(4):269-279. DOI: 10.4212/cjhp.v69i4.1573.",
    "Montgomery MC, et al. Pharmacotherapy. 2019;39(7):756-766. DOI: 10.1002/phar.2273.",
    "Soriano VV, Tesoro EP, Kane SP. Ann Pharmacother. 2017;51(8):669-674. https://doi.org/10.1177/1060028017707541",
    "NHS Dumfries and Galloway. Status Epilepticus Guidelines. July 2020, revised renal correction coefficient. https://www.nhsdghandbook.co.uk/wp-content/uploads/2020/11/Status-Epilepticus-Guidelines-July-2020.pdf",
    "Krasowski MD, et al. BMC Med Inform Decis Mak. 2012;12:7. DOI: 10.1186/1472-6947-12-7",
  ],
  tags: [
    "fenitoína",
    "phenytoin",
    "sheiner-tozer",
    "winter-tozer",
    "albumina",
    "uremia",
    "fenitoína livre",
    "adulto",
    "whitebook",
  ],
};
