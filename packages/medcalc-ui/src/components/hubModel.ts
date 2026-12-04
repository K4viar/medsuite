import { calculators, isCalculatorId } from "../registry/calculators";
import type { HubSearch } from "../registry/searchParams";
export { formatNavigationCategory as formatCategory } from "../registry/navigation";

let lastOpened: { search: string; entryKey: string } | undefined;
const searchKey = (search: HubSearch) =>
  JSON.stringify([search.q, search.category, search.intent, search.view]);

export function rememberHubResult(search: HubSearch, entryKey: string) {
  lastOpened = { search: searchKey(search), entryKey };
}

export function recalledHubResult(search: HubSearch): string | undefined {
  return lastOpened?.search === searchKey(search) ? lastOpened.entryKey : undefined;
}

export async function prefetchCalculator(id: string): Promise<void> {
  if (!isCalculatorId(id)) return;
  try {
    await calculators[id]?.();
  } catch {
    return;
  }
}
