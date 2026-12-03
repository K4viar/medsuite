import type { getPatient } from "../../lib/api";

export type Patient = NonNullable<Awaited<ReturnType<typeof getPatient>>["patient"]>;
export type Tab =
  "resumo" | "linha" | "consulta" | "receitas" | "exames" | "atestados" | "revisoes" | "cadastro";
