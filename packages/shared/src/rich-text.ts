export function plainTextRun(text: string, struck: boolean): string {
  return struck ? `[Tachado: ${text}]` : text;
}

export function richTextToPlainText(node: unknown): string {
  if (!node || typeof node !== "object" || !("type" in node)) return "";
  if (node.type === "text") {
    if (!("text" in node) || typeof node.text !== "string") return "";
    const struck =
      "marks" in node &&
      Array.isArray(node.marks) &&
      node.marks.some(
        (mark: unknown) =>
          mark !== null && typeof mark === "object" && "type" in mark && mark.type === "strike",
      );
    return plainTextRun(node.text, struck);
  }
  if (node.type === "hardBreak") return "\n";
  if (node.type === "horizontalRule") return "---";
  const children =
    "content" in node && Array.isArray(node.content) ? node.content.map(richTextToPlainText) : [];
  if (node.type === "taskItem") {
    const attrs = "attrs" in node ? node.attrs : undefined;
    const checked =
      attrs !== null && typeof attrs === "object" && "checked" in attrs && attrs.checked === true;
    return `${checked ? "[x]" : "[ ]"} ${children.join("\n")}`;
  }
  return children.join(
    node.type === "paragraph" || node.type === "heading" || node.type === "codeBlock" ? "" : "\n",
  );
}
