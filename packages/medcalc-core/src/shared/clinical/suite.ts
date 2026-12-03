import type { CalculatorMetadata, CalculatorTool } from "../../registry/contracts";

export interface CalculatorSuiteMode<Component> {
  id: string;
  metadata: CalculatorMetadata;
  Component: Component;
}

export function createSuiteMode<Component>(
  metadata: CalculatorMetadata,
  component: Component,
): CalculatorSuiteMode<Component> {
  return { id: metadata.id, metadata, Component: component };
}

export function collectSuiteReferences(metadataItems: readonly CalculatorMetadata[]): string[] {
  return Array.from(new Set(metadataItems.flatMap((metadata) => metadata.references)));
}

export function collectSuiteTools(metadataItems: readonly CalculatorMetadata[]): CalculatorTool[] {
  return metadataItems.flatMap<CalculatorTool>((metadata) => {
    const entry = {
      id: metadata.id,
      name: metadata.name,
      description: metadata.description,
      tags: metadata.tags,
      mode: metadata.id,
      references: metadata.references,
      version: metadata.version,
    };
    return metadata.tools?.length
      ? metadata.tools.map((tool) => ({
          ...tool,
          references: tool.references ?? metadata.references,
          version: tool.version ?? metadata.version,
          mode: metadata.id,
        }))
      : [entry];
  });
}

export function collectSuiteTags(
  metadataItems: readonly CalculatorMetadata[],
  aliases: readonly string[] = [],
): string[] {
  return Array.from(
    new Set([
      ...metadataItems.flatMap((metadata) => [metadata.name, metadata.id, ...metadata.tags]),
      ...aliases,
    ]),
  );
}
