import type { CalculatorMetadata } from "../../../registry/contracts";
export const metadata: CalculatorMetadata = {
  id: "rox-index",
  name: "Índice ROX",
  category: "respiratory-oxygenation",
  description:
    "Oxigenação e frequência respiratória em adultos com pneumonia em cânula nasal de alto fluxo (CNAF)",
  version: "1.0.1",
  references: [
    "Roca O, et al. An Index Combining Respiratory Rate and Oxygenation to Predict Outcome of Nasal High-Flow Therapy. Am J Respir Crit Care Med. 2019;199:1368–1376. DOI: 10.1164/rccm.201803-0589OC",
    "Roca O, Caralt B, Ricard JD. Reply to Tatkov, to Karim and Esquinas, and to Tulaimat. Am J Respir Crit Care Med. 2019;200:117–119. DOI: 10.1164/rccm.201903-0571LE",
  ],
  tags: ["ROX", "CNAF", "HFNC", "alto fluxo", "pneumonia", "oxigenação", "frequência respiratória"],
};
