import { expect, test } from "bun:test";
import { buildRevisionDiff } from "../src/lib/revision-diff";

test("labels clinical fields in Portuguese and humanizes unfamiliar keys", () => {
  expect(
    buildRevisionDiff(
      { fullName: "Ana Silva", documentId: "123", preferredContactMethod: "Telefone" },
      { fullName: "Ana Santos", documentId: "123", preferredContactMethod: "Telefone" },
    ),
  ).toEqual([
    {
      key: "fullName",
      label: "Nome completo",
      before: "Ana Silva",
      after: "Ana Santos",
      changed: true,
    },
    { key: "documentId", label: "CPF", before: "123", after: "123", changed: false },
    {
      key: "preferredContactMethod",
      label: "Preferred contact method",
      before: "Telefone",
      after: "Telefone",
      changed: false,
    },
  ]);
});

test("reads ProseMirror paragraphs and uses one field for each clinical note", () => {
  const note = {
    type: "doc",
    content: [
      { type: "heading", content: [{ type: "text", text: "Evolução" }] },
      {
        type: "paragraph",
        content: [
          { type: "text", text: "Sem dor." },
          { type: "hardBreak" },
          { type: "text", text: "Em observação." },
        ],
      },
    ],
  };

  expect(
    buildRevisionDiff(
      { noteJson: note, contentHtml: "<p>Cópia antiga</p>" },
      { clinicalNote: "Alta prevista.", noteJson: note, contentHtml: "<p>Cópia antiga</p>" },
    ),
  ).toEqual([
    {
      key: "clinicalNote",
      label: "Conteúdo clínico",
      before: "Evolução\nSem dor.\nEm observação.",
      after: "Alta prevista.",
      changed: true,
    },
  ]);

  expect(
    buildRevisionDiff(null, { richTextContentJson: note, renderedHtml: "<p>Cópia</p>" }),
  ).toMatchObject([{ after: "Evolução\nSem dor.\nEm observação." }]);
});

test("removes HTML markup while preserving line breaks, entities and literal comparisons", () => {
  expect(
    buildRevisionDiff(
      { clinicalNote: "PA < 120 e idade > 18" },
      {
        contentHtml:
          '<p title="PA > referência">PA &lt; 120<br>Segue &amp; observa&#231;&#227;o.</p><p>Revisar &quot;amanhã&quot;.</p>',
      },
    ),
  ).toMatchObject([
    {
      before: "PA < 120 e idade > 18",
      after: 'PA < 120\nSegue & observação.\nRevisar "amanhã".',
      changed: true,
    },
  ]);
});

test("formats exam lists, structured medications and booleans", () => {
  expect(
    buildRevisionDiff(null, {
      requestedExams: ["Hemograma", "TSH"],
      medications: [
        { medicationName: "Dipirona", dose: "500 mg", frequency: "8/8 h" },
        { name: "Outro medicamento", dose: "", frequency: "1 vez ao dia" },
      ],
      active: false,
    }),
  ).toMatchObject([
    { label: "Exames solicitados", after: "Hemograma, TSH" },
    { label: "Medicamentos", after: "Dipirona — 500 mg · 8/8 h\nOutro medicamento — 1 vez ao dia" },
    { label: "Ativo", after: "Não" },
  ]);
});

test("filters internal metadata and distinguishes changes from equivalent clinical values", () => {
  const stable = { title: "Consulta", notes: "", activeProblems: [], active: true, value: 0 };
  const before = { ...stable, id: "old", updatedAt: "old", version: 1 };
  const after = {
    ...stable,
    notes: null,
    active: false,
    patientId: "new",
    consultationId: "new",
    createdAt: "new",
    requestId: "new",
    schemaVersion: 2,
    revision: 2,
  };
  const entries = buildRevisionDiff(before, after);
  expect(entries.filter((entry) => entry.changed)).toEqual([
    { key: "active", label: "Ativo", before: "Sim", after: "Não", changed: true },
  ]);
  expect(entries.filter((entry) => !entry.changed).map((entry) => entry.key)).toEqual([
    "title",
    "notes",
    "activeProblems",
    "value",
  ]);
  expect(entries.find((entry) => entry.key === "value")?.after).toBe("0");
});

test("handles creation, removal and snapshots without clinical values", () => {
  expect(buildRevisionDiff(null, null)).toEqual([]);
  expect(buildRevisionDiff(undefined, { id: "internal" })).toEqual([]);
  expect(buildRevisionDiff(null, { notes: "  " })).toMatchObject([
    { before: "Sem registro", after: "Sem registro", changed: false },
  ]);
  expect(buildRevisionDiff({ notes: "Queixa relatada" }, null)).toEqual([
    {
      key: "notes",
      label: "Observações",
      before: "Queixa relatada",
      after: "Sem registro",
      changed: true,
    },
  ]);
});
