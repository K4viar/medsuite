import { describe, expect, it } from "bun:test";
import { structureClinicalNote } from "../src/lib/clinical-note-structuring";

describe("clinical note structuring", () => {
  it("groups free text into SOAP sections using local clinical cues", () => {
    const structured = structureClinicalNote({
      type: "doc",
      content: [
        paragraph("Motivo: dor lombar há 3 dias"),
        paragraph("Exame físico: sem déficit neurológico"),
        paragraph("Hipótese: lombalgia mecânica"),
        paragraph("Conduta: analgesia e retorno se piora"),
      ],
    });

    expect(extractText(structured)).toEqual([
      "Subjetivo",
      "dor lombar há 3 dias",
      "Objetivo",
      "sem déficit neurológico",
      "Avaliação",
      "lombalgia mecânica",
      "Plano",
      "analgesia e retorno se piora",
    ]);
  });

  it("keeps unlabeled blocks in the current section and skips SOAP titles as body text", () => {
    const structured = structureClinicalNote({
      type: "doc",
      content: [
        { type: "heading", attrs: { level: 1 }, content: [{ type: "text", text: "Objetivo" }] },
        paragraph("Sem lesões."),
        paragraph("Relata dor durante a palpação."),
        paragraph("Hipótese: acompanhar sintomas"),
        paragraph("Sem outros achados."),
        paragraph("Conduta: retorno programado"),
        paragraph("Reavaliar em uma semana."),
      ],
    });

    expect(extractText(structured)).toEqual([
      "Subjetivo",
      "Não informado.",
      "Objetivo",
      "Sem lesões.",
      "Relata dor durante a palpação.",
      "Avaliação",
      "acompanhar sintomas",
      "Sem outros achados.",
      "Plano",
      "retorno programado",
      "Reavaliar em uma semana.",
    ]);
    expect(structureClinicalNote(structured)).toEqual(structured);
  });

  it("preserves marks and block structure inside the active section", () => {
    const markedText = [
      { type: "text", text: "sem", marks: [{ type: "bold" }, { type: "italic" }] },
      { type: "text", text: " edema", marks: [{ type: "underline" }, { type: "strike" }] },
      { type: "text", text: " PA", marks: [{ type: "code" }] },
      {
        type: "text",
        text: " laudo",
        marks: [{ type: "link", attrs: { href: "https://example.org" } }],
      },
    ];
    const lists = [
      { type: "bulletList", content: [{ type: "listItem", content: [paragraph("Primeiro")] }] },
      {
        type: "orderedList",
        attrs: { start: 3 },
        content: [{ type: "listItem", content: [paragraph("Terceiro")] }],
      },
      {
        type: "taskList",
        content: [
          { type: "taskItem", attrs: { checked: true }, content: [paragraph("Conferido")] },
        ],
      },
    ];
    const quote = { type: "blockquote", content: [paragraph("Conduta: texto citado")] };
    const table = {
      type: "table",
      content: [
        {
          type: "tableRow",
          content: [
            { type: "tableHeader", content: [paragraph("Medida")] },
            { type: "tableCell", content: [paragraph("120/80")] },
          ],
        },
      ],
    };

    const structured = structureClinicalNote({
      type: "doc",
      content: [
        {
          type: "paragraph",
          attrs: { textAlign: "center" },
          content: [
            { type: "text", text: "Exame", marks: [{ type: "bold" }] },
            { type: "text", text: " físico: " },
            ...markedText,
          ],
        },
        ...lists,
        quote,
        table,
      ],
    });

    expect(structured.content?.slice(3, 9)).toEqual([
      { type: "paragraph", attrs: { textAlign: "center" }, content: markedText },
      ...lists,
      quote,
      table,
    ]);
    expect(structureClinicalNote(structured)).toEqual(structured);
  });

  it("keeps a nested cue as literal content across repeated structuring", () => {
    const structured = structureClinicalNote({
      type: "doc",
      content: [paragraph("Motivo: Conduta: termo citado na anamnese")],
    });

    expect(extractText(structured).slice(0, 3)).toEqual([
      "Subjetivo",
      "Motivo: Conduta: termo citado na anamnese",
      "Objetivo",
    ]);
    expect(structureClinicalNote(structured)).toEqual(structured);
  });
  it("uses explicit empty placeholders instead of inventing clinical facts", () => {
    const structured = structureClinicalNote({ type: "doc", content: [] });

    expect(extractText(structured)).toEqual([
      "Subjetivo",
      "Não informado.",
      "Objetivo",
      "Não informado.",
      "Avaliação",
      "Não informado.",
      "Plano",
      "Não informado.",
    ]);
  });
});

function paragraph(text: string) {
  return {
    type: "paragraph",
    content: [{ type: "text", text }],
  };
}

function extractText(node: unknown): string[] {
  if (!node || typeof node !== "object") {
    return [];
  }

  const typedNode = node as { text?: unknown; content?: unknown };
  const ownText = typeof typedNode.text === "string" ? [typedNode.text] : [];
  const childText = Array.isArray(typedNode.content) ? typedNode.content.flatMap(extractText) : [];
  return [...ownText, ...childText];
}
