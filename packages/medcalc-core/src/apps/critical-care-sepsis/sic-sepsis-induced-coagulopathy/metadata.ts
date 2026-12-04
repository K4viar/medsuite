import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "sic-sepsis-induced-coagulopathy",
  name: "Escore SIC",
  category: "critical-care-sepsis",
  description:
    "Triagem de coagulopatia induzida por sepse em adultos por plaquetas, PT-INR e SOFA de 4 sistemas",
  version: "1.2.0",
  references: [
    "Iba T, Di Nisio M, Levy JH, Kitamura N, Thachil J. BMJ Open. 2017;7:e017046. DOI: 10.1136/bmjopen-2017-017046",
    "Iba T, Levy JH, Yamakawa K, Thachil J, Warkentin TE, Levi M, et al. Proposal of a two-step process for the diagnosis of sepsis-induced disseminated intravascular coagulation. J Thromb Haemost. 2019;17(8):1265-1268. DOI: 10.1111/jth.14482",
    "Iba T, Levi M, Thachil J, Helms J, Scarlatescu E, Levy JH. Communication from the Scientific and Standardization Committee of the International Society on Thrombosis and Haemostasis on sepsis-induced coagulopathy in the management of sepsis. J Thromb Haemost. 2023;21(1):145-153. DOI: 10.1016/j.jtha.2022.10.022",
    "Iba T, et al. ISTH SSC. Updated definition and scoring of disseminated intravascular coagulation in 2025. https://www.jthjournal.org/article/S1538-7836(25)00220-X/fulltext",
    "Iba T, Umemura Y, Watanabe E, Wada T, Hayashida K, Kushimoto S. Sepsis-induced coagulopathy (SIC) in the management of sepsis. Ann Intensive Care. 2024;14:147. DOI: 10.1186/s13613-024-01380-5",
  ],
  tags: [
    "sic",
    "sepsis-induced coagulopathy",
    "coagulopatia induzida por sepse",
    "sepse",
    "adultos",
    "dic",
    "isth",
    "whitebook",
  ],
};
