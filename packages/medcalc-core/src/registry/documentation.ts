import type { CalculatorMetadata, CalculatorTool } from "./contracts";
import {
  correspondenceLabels,
  documentationTopicLabels,
  sourceCheckLabels,
  type PreparedInstrumentDocumentation,
} from "./documentationTypes";

export interface ClinicalSource {
  citation: string;
  href?: string | undefined;
}

export interface ScientificEvidenceConfig {
  evidenceDocument: string;
  evidenceCalculatorIds: readonly string[];
}

export function documentationKey(meta: CalculatorMetadata, tool?: CalculatorTool): string {
  return tool ? `${meta.id}/${tool.id}` : meta.id;
}

export function evidenceCalculatorId(
  ids: readonly string[],
  meta: CalculatorMetadata,
  tool?: CalculatorTool,
) {
  return [tool?.id, tool?.mode, meta.id].find((candidate) => candidate && ids.includes(candidate));
}

export function scientificEvidenceHref(
  config: ScientificEvidenceConfig,
  meta: CalculatorMetadata,
  tool?: CalculatorTool,
  baseUrl = "/",
): string {
  const calculatorId = evidenceCalculatorId(config.evidenceCalculatorIds, meta, tool);
  return `${baseUrl}lean-engine/${config.evidenceDocument}#${encodeURIComponent(calculatorId ?? "catalog")}`;
}

function trimTrailingPunctuation(value: string): string {
  let end = value.length;
  while (end > 0) {
    const ch = value[end - 1];
    if (ch !== "." && ch !== "," && ch !== ";") break;
    end -= 1;
  }
  return value.slice(0, end);
}

export function linkReference(citation: string): ClinicalSource {
  const rawDoi = citation.match(/\b(?:DOI:\s*|doi\.org\/)(10\.\d{4,9}\/\S+)/i)?.[1];
  const doi = rawDoi ? trimTrailingPunctuation(rawDoi) : undefined;
  if (doi) return { citation, href: `https://doi.org/${doi}` };
  const rawHref = citation.match(/https:\/\/[^\s<>]+/)?.[0];
  const href = rawHref ? trimTrailingPunctuation(rawHref) : undefined;
  return href ? { citation, href } : { citation };
}

export function getInstrumentDocumentation(
  meta: CalculatorMetadata,
  tool?: CalculatorTool,
  prepared?: PreparedInstrumentDocumentation,
) {
  const version = tool?.version ?? meta.version;
  const hasVersionMismatch = prepared !== undefined && prepared.implementationVersion !== version;
  const current = hasVersionMismatch ? undefined : prepared;
  return {
    name: tool?.name ?? meta.name,
    version,
    method: current?.method,
    population: current?.population,
    limitations: current?.limitations,
    sources: current?.sources ?? (tool?.references ?? meta.references).map(linkReference),
    review: "Não há revisão clínica independente registrada nesta versão.",
    prepared: current,
    hasVersionMismatch,
  };
}

export type ResolvedInstrumentDocumentation = ReturnType<typeof getInstrumentDocumentation>;

export function clinicalSourceHref(source: ClinicalSource): string | undefined {
  if (!source.href) return undefined;
  try {
    const url = new URL(source.href);
    return url.protocol === "https:" && !url.username && !url.password ? url.href : undefined;
  } catch {
    return undefined;
  }
}

export function documentationSections(
  doc: ResolvedInstrumentDocumentation,
): { title: string; paragraphs?: string[]; items?: string[] }[] {
  if (!doc.prepared)
    return [
      {
        title: "Método",
        paragraphs: [
          doc.method ??
            "Método ainda não documentado nesta seção. Consulte as fontes e os avisos do instrumento.",
        ],
      },
      {
        title: "População",
        paragraphs: [
          doc.population ??
            "A população e os limites de uso ainda não foram estruturados nesta documentação. Consulte a fonte e os avisos do instrumento.",
        ],
      },
      ...(doc.limitations ? [{ title: "Limitações", paragraphs: [doc.limitations] }] : []),
      ...(doc.hasVersionMismatch
        ? [
            {
              title: "Documento desatualizado",
              paragraphs: [
                "A versão documentada não corresponde à implementação aberta. O texto anterior não é apresentado como válido para esta versão.",
              ],
            },
          ]
        : []),
    ];
  const prepared = doc.prepared;
  return [
    { title: documentationTopicLabels.method, paragraphs: [prepared.method] },
    { title: documentationTopicLabels.population, paragraphs: [prepared.population] },
    {
      title: documentationTopicLabels.inputs,
      items: prepared.inputs.map(
        (input) => `${input.label} — ${input.unit}${input.notes ? `. ${input.notes}` : ""}`,
      ),
    },
    { title: documentationTopicLabels.calculation, paragraphs: [prepared.calculation] },
    { title: documentationTopicLabels.thresholds, paragraphs: [prepared.thresholds] },
    { title: documentationTopicLabels.interpretation, paragraphs: [prepared.interpretation] },
    { title: documentationTopicLabels.limitations, paragraphs: [prepared.limitations] },
    { title: documentationTopicLabels.variant, paragraphs: [prepared.variant] },
    {
      title: "Estado da documentação",
      items: [
        `Documentação preparada para a implementação ${prepared.implementationVersion}.`,
        "Conferência técnica das fontes: o alcance e as limitações de acesso estão registrados em cada referência abaixo.",
        `${correspondenceLabels[prepared.correspondence.status]}. ${prepared.correspondence.summary}`,
        "Revisão clínica humana: pendente. Preparar o documento ou comparar código com uma fonte não equivale a validação clínica, certificação ou autorização de publicação.",
      ],
    },
    ...(prepared.discrepancies.length
      ? [
          {
            title: "Divergências e decisões pendentes",
            items: prepared.discrepancies.map(
              (item) =>
                `Afirmação: ${item.claim} Implementação observada: ${item.observed} Fontes consultadas: ${item.sources.map((id) => prepared.sources.find((source) => source.id === id)?.citation ?? id).join("; ")} Natureza: ${item.nature} Decisão clínica humana: ${item.humanDecision}`,
            ),
          },
        ]
      : []),
  ];
}

export function sourceVerificationText(
  source: ClinicalSource | PreparedInstrumentDocumentation["sources"][number],
): string | undefined {
  if (!("technicalCheck" in source)) return undefined;
  return `${sourceCheckLabels[source.technicalCheck.status]} em ${source.technicalCheck.checkedOn} (consulta técnica, UTC). ${source.technicalCheck.note} Tópicos relacionados: ${source.supports.map((topic) => documentationTopicLabels[topic]).join(", ")}.`;
}
