const tones = [
  "bg-clinical-primary/12 text-clinical-primary",
  "bg-clinical-accent-surface text-clinical-text",
  "bg-clinical-info-surface text-clinical-text",
  "bg-clinical-success-surface text-clinical-text",
];

export function Avatar({ name, className = "" }: { name: string; className?: string }) {
  const [first, ...rest] = name.trim().split(/\s+/u);
  const initials = [first, rest.at(-1)].map((part) => Array.from(part ?? "")[0] ?? "").join("");
  const hash = Array.from(name.trim().toLocaleLowerCase("pt-BR")).reduce(
    (value, letter) => (value * 31 + (letter.codePointAt(0) ?? 0)) >>> 0,
    0,
  );

  return (
    <span
      aria-hidden="true"
      className={`inline-grid size-9 shrink-0 place-items-center rounded-full text-xs font-semibold ${tones[hash % tones.length]} ${className}`}
    >
      {initials.toLocaleUpperCase("pt-BR") || "?"}
    </span>
  );
}
