export const source =
  "Catálogo local MVP, não substitui CID-10/bulário oficial nem revisão clínica profissional.";
export const cidReferences = [
  { code: "I10", description: "Hipertensão essencial primária" },
  { code: "E11", description: "Diabetes mellitus não-insulino-dependente" },
  { code: "J06.9", description: "Infecção aguda das vias aéreas superiores não especificada" },
  { code: "M54.5", description: "Dor lombar baixa" },
  { code: "N39.0", description: "Infecção do trato urinário de localização não especificada" },
  { code: "F41.1", description: "Ansiedade generalizada" },
  { code: "K21.9", description: "Doença de refluxo gastroesofágico sem esofagite" },
] as const;
export const medicationReferences = [
  {
    name: "Losartana",
    commonDose: "50 mg",
    route: "VO",
    frequency: "1x ao dia",
    notes: "Monitorar pressão, potássio e função renal.",
  },
  {
    name: "Metformina",
    commonDose: "850 mg",
    route: "VO",
    frequency: "1-2x ao dia",
    notes: "Usar com refeições; revisar função renal.",
  },
  {
    name: "Sinvastatina",
    commonDose: "20 mg",
    route: "VO",
    frequency: "à noite",
    notes: "Revisar interações e sintomas musculares.",
  },
  {
    name: "Omeprazol",
    commonDose: "20 mg",
    route: "VO",
    frequency: "1x ao dia",
    notes: "Preferir antes do café da manhã.",
  },
  {
    name: "Amoxicilina",
    commonDose: "500 mg",
    route: "VO",
    frequency: "8/8h",
    notes: "Confirmar alergias antes de prescrever.",
  },
  {
    name: "AAS",
    commonDose: "100 mg",
    route: "VO",
    frequency: "1x ao dia",
    notes: "Atenção a sangramento e uso concomitante de anticoagulantes.",
  },
  {
    name: "Varfarina",
    commonDose: "5 mg",
    route: "VO",
    frequency: "conforme INR",
    notes: "Exige monitoramento de INR e revisão de interações.",
  },
] as const;
export function filterReferences<T extends Record<string, string>>(
  items: readonly T[],
  search: string,
): T[] {
  const term = normalize(search);
  return items.filter((item) =>
    Object.values(item).some((value) => normalize(value).includes(term)),
  );
}
function normalize(value: string): string {
  return value
    .normalize("NFD")
    .replace(/\p{Diacritic}/gu, "")
    .toLowerCase();
}
