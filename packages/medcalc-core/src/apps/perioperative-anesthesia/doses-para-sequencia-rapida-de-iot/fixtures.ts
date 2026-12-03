import type { ClinicalFixture } from "../../../shared/clinical/index";

import type { RsiDosingInput, RsiDosingResult } from "./schema";

export const fixtures: Array<ClinicalFixture<RsiDosingInput, RsiDosingResult>> = [
  {
    id: "rsi-70kg-adulto-pct",
    label: "Adulto 70 kg — peso corporal total",
    description:
      "Comparação das cinco opções de RSI IV com o mesmo peso corporal total, após confirmação de preparo e da base comum pelo protocolo.",
    input: {
      ageYears: 40,
      medication: "all",
      weightKg: 70,
      weightBasis: "total-body-weight",
      rsiSafetyConfirmed: true,
    },
    expected: {
      title: "Sequência rápida de IOT — suporte de dose",
      value: 70,
      unit: "kg",
      tone: "info",
      population: "adult",
      route: "IV",
      weightBasis: "total-body-weight",
      isPrescriptive: false,
      doses: [
        {
          medication: "Etomidato",
          role: "Indução",
          route: "IV",
          dosePerKgText: "0.3 mg/kg",
          doseRangePerKgText: "0.2-0.6 mg/kg",
          doseText: "21 mg IV",
          doseRangeText: "14-42 mg IV",
          caution:
            "Na obesidade, a ABRAMEDE/ABESO usa peso corporal total para etomidato. Usual RSI 0,3 mg/kg; a bula adulta descreve 0,2–0,6 mg/kg individualizados. Reduza em idosos/debilitados conforme protocolo.",
        },
        {
          medication: "Cetamina",
          role: "Indução",
          route: "IV",
          dosePerKgText: "2 mg/kg",
          doseRangePerKgText: "1-2 mg/kg",
          doseText: "140 mg IV",
          doseRangeText: "70-140 mg IV",
          caution:
            "Na obesidade, a ABRAMEDE/ABESO usa peso corporal total nas classes I–II e peso ideal na classe III ou superior para cetamina. AMIB/SBPT descreve 1–2 mg/kg (referência 2 mg/kg); titule e evite quando elevação importante da pressão for perigosa.",
        },
        {
          medication: "Propofol",
          role: "Indução",
          route: "IV",
          dosePerKgText: "2 mg/kg",
          doseRangePerKgText: "1.5-3 mg/kg",
          doseText: "140 mg IV",
          doseRangeText: "105-210 mg IV",
          caution:
            "Na obesidade, a ABRAMEDE/ABESO usa peso magro para a indução com propofol. AMIB/SBPT descreve 1,5–3 mg/kg; hipotensão é dose-dependente. Bula reduz a dose em idosos, debilitados ou ASA III/IV.",
        },
        {
          medication: "Succinilcolina",
          role: "Bloqueio neuromuscular",
          route: "IV",
          dosePerKgText: "1.5 mg/kg",
          doseRangePerKgText: "1-2 mg/kg",
          doseText: "105 mg IV",
          doseRangeText: "70-140 mg IV",
          caution:
            "Na obesidade, a ABRAMEDE/ABESO e a SOBA usam peso corporal total para succinilcolina. RSI usual 1,5 mg/kg; a tabela AMIB/SBPT de bloqueadores lista 1–2 mg/kg. Confira contraindicações de hipercalemia, miopatia, queimadura/trauma/desnervação e hipertermia maligna.",
        },
        {
          medication: "Rocurônio",
          role: "Bloqueio neuromuscular",
          route: "IV",
          dosePerKgText: "1.2 mg/kg",
          doseRangePerKgText: "0.6-1.2 mg/kg",
          doseText: "84 mg IV",
          doseRangeText: "42-84 mg IV",
          caution:
            "Na obesidade, a ABRAMEDE/ABESO usa peso magro ou ideal para rocurônio, e a SOBA indica peso magro. A bula EUA especifica peso real para a dose inicial de 0,6 mg/kg. Escolha um protocolo completo. Este painel segue Ministério da Saúde/DailyMed: referência 1,2 mg/kg e faixa 0,6–1,2 mg/kg. A tabela RSI AMIB/SBPT lista 1,5 mg/kg; não misture os protocolos e confirme a fonte institucional escolhida.",
        },
      ],
      metrics: [
        { label: "Indução", value: 3, unit: "opções" },
        { label: "Bloqueio", value: 2, unit: "opções" },
        { label: "Via", value: "IV" },
        { label: "Base do peso", value: "peso corporal total (PCT)" },
      ],
      breakdown: [
        {
          label: "Etomidato",
          value:
            "Indução: 21 mg IV; faixa 14-42 mg IV; 0.3 mg/kg (faixa 0.2-0.6 mg/kg). Na obesidade, a ABRAMEDE/ABESO usa peso corporal total para etomidato. Usual RSI 0,3 mg/kg; a bula adulta descreve 0,2–0,6 mg/kg individualizados. Reduza em idosos/debilitados conforme protocolo.",
        },
        {
          label: "Cetamina",
          value:
            "Indução: 140 mg IV; faixa 70-140 mg IV; 2 mg/kg (faixa 1-2 mg/kg). Na obesidade, a ABRAMEDE/ABESO usa peso corporal total nas classes I–II e peso ideal na classe III ou superior para cetamina. AMIB/SBPT descreve 1–2 mg/kg (referência 2 mg/kg); titule e evite quando elevação importante da pressão for perigosa.",
        },
        {
          label: "Propofol",
          value:
            "Indução: 140 mg IV; faixa 105-210 mg IV; 2 mg/kg (faixa 1.5-3 mg/kg). Na obesidade, a ABRAMEDE/ABESO usa peso magro para a indução com propofol. AMIB/SBPT descreve 1,5–3 mg/kg; hipotensão é dose-dependente. Bula reduz a dose em idosos, debilitados ou ASA III/IV.",
        },
        {
          label: "Succinilcolina",
          value:
            "Bloqueio neuromuscular: 105 mg IV; faixa 70-140 mg IV; 1.5 mg/kg (faixa 1-2 mg/kg). Na obesidade, a ABRAMEDE/ABESO e a SOBA usam peso corporal total para succinilcolina. RSI usual 1,5 mg/kg; a tabela AMIB/SBPT de bloqueadores lista 1–2 mg/kg. Confira contraindicações de hipercalemia, miopatia, queimadura/trauma/desnervação e hipertermia maligna.",
        },
        {
          label: "Rocurônio",
          value:
            "Bloqueio neuromuscular: 84 mg IV; faixa 42-84 mg IV; 1.2 mg/kg (faixa 0.6-1.2 mg/kg). Na obesidade, a ABRAMEDE/ABESO usa peso magro ou ideal para rocurônio, e a SOBA indica peso magro. A bula EUA especifica peso real para a dose inicial de 0,6 mg/kg. Escolha um protocolo completo. Este painel segue Ministério da Saúde/DailyMed: referência 1,2 mg/kg e faixa 0,6–1,2 mg/kg. A tabela RSI AMIB/SBPT lista 1,5 mg/kg; não misture os protocolos e confirme a fonte institucional escolhida.",
        },
      ],
      interpretation: {
        severity: "moderate",
        summary:
          "Suporte de cálculo para RSI em adulto (40 anos), 70 kg (peso corporal total (PCT)). Resultado não prescritivo.",
        recommendationLevel: "not-applicable",
        recommendations: [
          "Escolha um único agente de indução e um bloqueador neuromuscular conforme fisiologia, contraindicações, alergias e protocolo local; não combine opções nem trate a faixa exibida como prescrição.",
          "Administre sedativo-hipnótico adequado antes ou junto do bloqueador; deixe analgesia/sedação pós-intubação pronta antes da paralisia sempre que possível.",
          "Confirme apresentação, concentração, via IV, dose final, eventuais limites máximos e arredondamento com a bula e o protocolo institucional antes de administrar.",
        ],
        warnings: [
          {
            level: "danger",
            message:
              "Não administre bloqueador neuromuscular a paciente consciente nem sem equipe treinada, monitorização, oxigênio/ventilação, acesso IV e plano de resgate de via aérea imediatamente disponíveis.",
          },
          {
            level: "caution",
            message:
              "O peso informado é aplicado igualmente às opções e não é convertido automaticamente para peso ideal, ajustado, magro ou outro escalar; não há limite máximo por fármaco codificado. Em obesidade, baixo peso, edema, amputação, gestação/cesariana ou extremos corporais, confirme o peso escalar e o limite específico de cada fármaco no protocolo local; não reutilize esta saída sem essa confirmação.",
          },
          {
            level: "caution",
            message:
              "Succinilcolina: contraindicada em miopatias, hipersensibilidade, suscetibilidade pessoal/familiar à hipertermia maligna ou após a fase aguda de grandes queimaduras, trauma múltiplo, desnervação extensa ou lesão de neurônio motor superior; evite em hipercalemia, doenças neurológicas/neuromusculares e déficit de colinesterase plasmática, e confirme ECG/eletrólitos conforme protocolo.",
          },
          {
            level: "caution",
            message:
              "Rocurônio: contraindicado em hipersensibilidade ao fármaco ou a outros bloqueadores neuromusculares; tenha ventilação, oxigênio, monitorização neuromuscular e antagonista quando indicados, pois o bloqueio pode durar mais que o da succinilcolina. A bula DailyMed não recomenda RSI em cesariana; gestação/obstetrícia exige protocolo específico.",
          },
          {
            level: "caution",
            message:
              "Cetamina: contraindicada se uma elevação importante da pressão for perigosa ou houver hipersensibilidade; pode elevar PA/FC e também causar depressão cardiovascular em catecolamina-depleção. Propofol: contraindicado em hipersensibilidade ao produto/componentes e, conforme a bula consultada, alergia a ovo/soja; não recomendado em obstetrícia/cesárea e pode causar hipotensão/apneia, sobretudo em idosos, debilitados, ASA III/IV ou choque. Etomidato: contraindicado em hipersensibilidade, não fornece analgesia e pode suprimir o córtex adrenal. Em choque, instabilidade, doença cardiovascular ou hipertensão intracraniana, a escolha e a titulação são exclusivamente clínicas.",
          },
          {
            level: "info",
            message:
              "As fontes divergem em alguns valores: AMIB/SBPT (tabela RSI) lista rocurônio 1,5 mg/kg, enquanto o Ministério da Saúde e a bula DailyMed usam 1,2 mg/kg ou 0,6–1,2 mg/kg. Este painel implementa a faixa 0,6–1,2 mg/kg (ref. 1,2) e não mistura protocolos; siga a fonte institucional escolhida.",
          },
        ],
      },
    },
  },
];
