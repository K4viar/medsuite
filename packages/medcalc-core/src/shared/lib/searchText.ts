const COMBINING_MARKS = /[\u0300-\u036f]/g;
const SEARCH_SEPARATORS = /[\s!"#$%&'()*+,./:;<=>?@[\\\]^_`{|}~\u2010-\u2015-]+/g;

export function normalizeSearchText(value: string): string {
  return value
    .normalize("NFKD")
    .replace(COMBINING_MARKS, "")
    .toLowerCase()
    .replace(SEARCH_SEPARATORS, " ")
    .trim()
    .replace(/\s+/g, " ");
}
