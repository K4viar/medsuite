import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "vte-diagnostic",
  name: "Diagnóstico VTE",
  category: "thrombosis-bleeding",
  description:
    "Suporte prático para Wells PE, PERC, D-dímero ajustado por idade, YEARS e Wells DVT",
  version: "1.2.0",
  references: [
    "Wells PS, et al. Ann Intern Med. 2001;135(2):98-107. DOI: 10.7326/0003-4819-135-2-200107170-00010",
    "Kline JA, et al. J Thromb Haemost. 2004;2(8):1247-1255. DOI: 10.1111/j.1538-7836.2004.00790.x",
    "Righini M, et al. JAMA. 2014;311(11):1117-1124. DOI: 10.1001/jama.2014.2135",
    "van der Hulle T, et al. Lancet. 2017;390(10091):289-297. DOI: 10.1016/S0140-6736(17)30885-1",
    "Wells PS, et al. Lancet. 1997;350(9094):1795-1798. DOI: 10.1016/S0140-6736(97)08140-3",
    "Wells PS, et al. N Engl J Med. 2003;349:1227-1235. DOI: 10.1056/NEJMoa023153. Tabela 1.",
    "Diretriz Conjunta sobre Tromboembolismo Venoso. Arq Bras Cardiol. 2022;118(4):797-857. DOI: 10.36660/abc.20220213",
    "Diretriz Brasileira de Atendimento à Dor Torácica na Unidade de Emergência. Arq Bras Cardiol. 2025;122(9):e20250620. DOI: 10.36660/abc.20250620",
    "2026 AHA/ACC Multisociety Guideline for Acute Pulmonary Embolism. J Am Coll Cardiol. 2026. DOI: 10.1016/j.jacc.2025.11.005",
  ],
  tools: [
    {
      id: "wells-pe",
      name: "Wells para TEP",
      description: "Probabilidade clínica de embolia pulmonar em adultos.",
      tags: ["Wells PE", "Wells EP", "escore de wells para tep"],
      selection: "wells-pe",
    },
    {
      id: "perc",
      name: "PERC",
      description: "Critérios de exclusão de TEP em adultos com baixa probabilidade pré-teste.",
      tags: ["regra perc embolia pulmonar"],
      selection: "perc",
    },
    {
      id: "age-adjusted-d-dimer",
      name: "D-dímero ajustado por idade",
      description:
        "Interpretação do D-dímero em adultos conforme probabilidade pré-teste e unidade.",
      tags: ["d-dímero", "d dimero", "dímero d"],
      selection: "age-adjusted-d-dimer",
    },
    {
      id: "years",
      name: "YEARS",
      description: "Estratégia diagnóstica de TEP em adultos com critérios YEARS e D-dímero.",
      tags: ["years", "tep"],
      selection: "years",
    },
    {
      id: "wells-dvt",
      name: "Wells para TVP",
      description: "Probabilidade clínica de trombose venosa profunda em adultos.",
      tags: ["Wells DVT", "escore de wells para tvp", "tvp wells"],
      selection: "wells-dvt",
    },
  ],
  tags: [
    "vte",
    "tep",
    "tvp",
    "d-dímero",
    "wells",
    "escore de wells para tep",
    "escore de wells para tvp",
    "perc",
    "regra perc embolia pulmonar",
    "years",
    "emergência",
  ],
};
