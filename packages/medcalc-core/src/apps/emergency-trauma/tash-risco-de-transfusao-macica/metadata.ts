import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "tash-risco-de-transfusao-macica",
  name: "TASH (Risco de Transfusão Maciça)",
  category: "emergency-trauma",
  description:
    "Modelo original TASH (trauma grave) para estimar probabilidade de transfusão maciça; não substitui ativação clínica do protocolo",
  version: "1.1.0",
  references: [
    "Yücel N, et al. J Trauma. 2006;60(6):1228-1237. DOI: 10.1097/01.ta.0000220386.84012.bf",
    "Maegele M, et al. Vox Sang. 2011;100(2):231-238. DOI: 10.1111/j.1423-0410.2010.01387.x",
    "Associação Brasileira de Hematologia, Hemoterapia e Terapia Celular. Consenso PBM: manejo da hemorragia crítica. 2024.",
  ],
  tags: [
    "tash",
    "transfusão maciça",
    "trauma",
    "hemorragia",
    "massive transfusion",
    "trauma associated severe hemorrhage",
    "whitebook",
  ],
};
