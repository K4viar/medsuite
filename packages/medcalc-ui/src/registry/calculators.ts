import { lazy, type LazyExoticComponent } from "react";

import type { CalculatorComponent, CalculatorMetadata } from "./contracts";
import { appLoaders, metadataModules } from "./app-loaders";

type CalculatorLoader = () => Promise<{ default: CalculatorComponent }>;
export const calculators: Record<string, CalculatorLoader> = {};
export const METADATA: Record<string, CalculatorMetadata> = {};
export const lazyCalculators: Record<string, LazyExoticComponent<CalculatorComponent>> = {};

const metadataEntries = Object.entries(metadataModules)
  .map(([metadataPath, metadata]) => ({
    appPath: metadataPath.replace(/metadata\.ts$/, "App.tsx"),
    metadata,
  }))
  .toSorted((left, right) => left.metadata.id.localeCompare(right.metadata.id));

for (const { appPath, metadata } of metadataEntries) {
  const load = appLoaders[appPath];
  if (!load) throw new Error(`Missing App.tsx for calculator ${metadata.id}`);
  if (Object.hasOwn(METADATA, metadata.id))
    throw new Error(`Duplicate calculator id: ${metadata.id}`);

  METADATA[metadata.id] = metadata;
  calculators[metadata.id] = load;
  lazyCalculators[metadata.id] = lazy(load);
}

if (Object.keys(appLoaders).length !== metadataEntries.length) {
  throw new Error("Every public calculator App.tsx must have a sibling metadata.ts");
}

export type CalculatorId = keyof typeof calculators;

export function isCalculatorId(id: string): id is CalculatorId {
  return Object.hasOwn(calculators, id);
}

export function getLazyCalculator(id: CalculatorId): LazyExoticComponent<CalculatorComponent> {
  const component = lazyCalculators[id];
  if (!component) throw new Error(`Unknown calculator: ${id}`);
  return component;
}

export function getCalculatorMetadata(id: CalculatorId): CalculatorMetadata {
  const metadata = METADATA[id];
  if (!metadata) throw new Error(`Unknown calculator: ${id}`);
  return metadata;
}
