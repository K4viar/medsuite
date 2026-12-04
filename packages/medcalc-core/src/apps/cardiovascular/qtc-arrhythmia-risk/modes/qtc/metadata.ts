import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "qtc",
  name: "QTc",
  category: "cardiovascular",
  description:
    "QTc em adultos com estratégia de fórmula e limites da diretriz brasileira de ECG de 2022",
  version: "1.1.0",
  references: [
    "Bazett HC. Heart. 1920;7:353-370.",
    "Fridericia LS. Acta Med Scand. 1920;53:469-486.",
    "Sagie A, et al. Am J Cardiol. 1992;70(7):797-801. DOI: 10.1016/0002-9149(92)90562-D",
    "Hodges M, et al. J Am Coll Cardiol. 1983;1(2):694.",
    "Samesima N, et al. Diretriz da SBC sobre análise e emissão de laudos eletrocardiográficos — 2022. Arq Bras Cardiol. 2022;119(4):638-680. doi:10.36660/abc.20220623.",
    "AHA/ACCF Scientific Statement. Circulation. 2010. DOI: 10.1161/CIRCULATIONAHA.109.192704.",
  ],
  tags: ["qtc", "qt corrigido", "qt", "ecg", "torsades", "cardiologia"],
};
