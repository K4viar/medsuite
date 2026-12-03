import { expect, test } from "bun:test";
import { extractReportLabs } from "../src/lab-extraction";

const page = (text: string, number: number) => ({ page: number, text, blocks: text.split("\n") });

function extract(first: string, ...pages: string[]) {
  return extractReportLabs(
    { pages: [page(first, 1), ...pages.map((text, index) => page(text, index + 2))] },
    "synthetic-report",
  );
}

test("Portuguese report values retain raw evidence, explicit units and collection date", () => {
  const header = "Data da coleta: 14/02/2024";
  const raw = "  Creatinina sérica: 1,28 mg/dl Referência: 0,60 a 1,20  ";
  const rows = extract(
    header + "\n" + raw,
    "Ureia 38 mg/dL\nHemoglobina 13,4 g/dL\nPlaquetas 150.200 /mm3\nLeucócitos 5 200 /µL\nSódio 139 mmol/L\nPotássio 4,4 mEq/L\nHemoglobina glicada (HbA1c) 5,8%\nGlicose em jejum 90 mg/dL\nTSH 3,2 µUI/mL\nTGO (AST) 19 U/L\nTGP 22 UI/L\nBilirrubina total 1,2 mg/dL\nBilirrubina direta 0,3 mg/dL\nBilirrubina indireta 0,9 mg/dL\nProteína C-reativa 1,5 mg/L\nINR 1,0 sem unidade",
  );
  expect(rows.map(({ analyte, value, unit }) => [analyte, value, unit])).toEqual([
    ["creatinine", 1.28, "mg/dL"],
    ["urea", 38, "mg/dL"],
    ["hemoglobin", 13.4, "g/dL"],
    ["platelets", 150200, "células/mm³"],
    ["leukocytes", 5200, "células/µL"],
    ["sodium", 139, "mmol/L"],
    ["potassium", 4.4, "mEq/L"],
    ["hba1c", 5.8, "%"],
    ["glucose", 90, "mg/dL"],
    ["tsh", 3.2, "µIU/mL"],
    ["ast", 19, "U/L"],
    ["alt", 22, "U/L"],
    ["bilirubin_total", 1.2, "mg/dL"],
    ["bilirubin_direct", 0.3, "mg/dL"],
    ["bilirubin_indirect", 0.9, "mg/dL"],
    ["crp", 1.5, "mg/L"],
    ["inr", 1, "sem unidade"],
  ]);
  expect(rows[0]).toMatchObject({
    rawLabel: "Creatinina sérica",
    referenceRange: "0,60 a 1,20",
    collectionDate: "2024-02-14",
    evidence: { page: 1, excerpt: raw },
    collectionEvidence: { page: 1, excerpt: header },
  });
  expect(rows.at(-1)?.evidence.page).toBe(2);
});

test("missing fields and ambiguous values stay unresolved without inferring report metadata", () => {
  const rows = extract(
    "Emissão: 12/12/2024\nColeta: 31/02/2024\nUreia: 38 mg/dLX\nPCR: Não reagente\nAlbumina: 4,1 g/dL\nCreatinina: <0,5 mg/dL\nCreatinina: 0,6-1,2 mg/dL\nTSH: Referência: 2,4\nBilirrubina total: 1.234 mg/dL",
  );
  expect(
    rows.map(({ analyte, value, unit, collectionDate, collectionEvidence }) => [
      analyte,
      value,
      unit,
      collectionDate,
      collectionEvidence,
    ]),
  ).toEqual([
    ["urea", 38, null, null, null],
    ["crp", { kind: "qualitative", text: "Não reagente" }, null, null, null],
  ]);
  expect(extract("Coleta: 01/01/2024\nINR: 0,9", "Coleta: 02/01/2024")[0]).toMatchObject({
    unit: null,
    collectionDate: null,
  });
  for (const report of [
    "Coleta: 01/01/2024; Coleta: 02/01/2024\nINR: 0,9",
    "Coleta: 01/01/2024\nColeta: 31/02/2024\nINR: 0,9",
  ])
    expect(extract(report)[0]).toMatchObject({ collectionDate: null, collectionEvidence: null });
});
