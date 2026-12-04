import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "heart-score",
  name: "Escore HEART",
  category: "cardiovascular",
  description:
    "Estratificação de risco de eventos cardiovasculares maiores em pacientes com dor torácica aguda no pronto-socorro",
  version: "1.1.1",
  references: [
    "Six AJ, Backus BE, Kelder JC. Neth Heart J. 2008;16(6):191-196. DOI: 10.1007/BF03086144",
    "Backus BE, et al. Crit Pathw Cardiol. 2010;9(3):164-169. DOI: 10.1097/HPC.0b013e3181ec36d8",
    "Backus BE, et al. Int J Cardiol. 2013;168(3):2153-2158. DOI: 10.1016/j.ijcard.2013.01.255.",
    "Brady W, de Souza K. Turk J Emerg Med. 2018;18(2):47-51. DOI: 10.1016/j.tjem.2018.04.004",
    "Silva PGMB, et al. Diretriz Brasileira de Atendimento à Dor Torácica na Unidade de Emergência – 2025. Arq Bras Cardiol. 2025;122(9):e20250620. DOI: 10.36660/abc.20250620",
    "Gulati M, et al. 2021 AHA/ACC Guideline for the Evaluation and Diagnosis of Chest Pain. Circulation. 2021;144:e368-e454. DOI: 10.1161/CIR.0000000000001029",
  ],
  tags: [
    "dor torácica",
    "SCA",
    "MACE",
    "heart",
    "escore heart",
    "risco de evento coronariano",
    "emergência",
    "cardiologia",
    "estratificação de risco",
  ],
};
