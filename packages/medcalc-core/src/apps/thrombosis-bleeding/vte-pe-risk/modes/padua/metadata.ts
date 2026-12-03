import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "padua",
  name: "Escore de Padua",
  category: "thrombosis-bleeding",
  description: "Estratifica risco de tromboembolismo venoso em pacientes clínicos hospitalizados",
  version: "1.1.0",
  references: [
    "Barbar S, et al. J Thromb Haemost. 2010;8(11):2450-2457, Table 1. DOI: 10.1111/j.1538-7836.2010.04044.x",
    "EBSERH HC-UFMG. Protocolo 304 de profilaxia de TEV na UTI do adulto, 2022, Tabela 1.",
  ],
  tags: [
    "padua",
    "pádua",
    "risco de tev",
    "vte",
    "profilaxia",
    "paciente clínico",
    "internação",
    "whitebook",
  ],
};
