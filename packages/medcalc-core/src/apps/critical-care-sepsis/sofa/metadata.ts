import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "sofa",
  name: "Escore SOFA clássico (SOFA-1)",
  category: "critical-care-sepsis",
  description:
    "SOFA clássico/SOFA-1 e qSOFA complementar em adultos para quantificar disfunção orgânica e risco",
  version: "1.3.1",
  references: [
    "Vincent JL, et al. Intensive Care Med. 1996;22:707-710. DOI: 10.1007/BF01709751. Tabela 3, p. 708.",
    "Singer M, et al. JAMA. 2016;315(8):801-810. DOI: 10.1001/jama.2016.0287. Tabela 1 e Quadro 4.",
    "Lambden S, et al. Crit Care. 2019;23:374. DOI: 10.1186/s13054-019-2663-7",
    "Ranzani OT, et al. JAMA. 2025;334(23):2090-2103. DOI: 10.1001/jama.2025.20516 (SOFA-2, não implementado).",
    "Moreno R, et al. JAMA Netw Open. 2025;8(10):e2545040. DOI: 10.1001/jamanetworkopen.2025.45040 (consenso SOFA-2, não implementado).",
    "Surviving Sepsis Campaign. Intensive Care Med. 2026. DOI: 10.1007/s00134-026-08361-1.",
    "Instituto Latino Americano de Sepse. Implementação de protocolo gerenciado de sepse: protocolo clínico. Revisado em agosto de 2018.",
  ],
  tools: [
    {
      id: "sofa",
      name: "SOFA clássico (SOFA-1)",
      description: "Disfunção orgânica em adultos; total após avaliar os seis sistemas.",
      tags: ["SOFA", "escore sofa", "falência dos órgãos", "sofa 1"],
      selection: "sofa",
    },
    {
      id: "qsofa",
      name: "qSOFA",
      description: "Avaliação complementar em adultos; não usar como rastreio único preferencial.",
      tags: ["qsofa", "escore qsofa", "quick sofa"],
      selection: "qsofa",
    },
  ],
  tags: [
    "sofa",
    "escore sofa",
    "falência dos órgãos",
    "qsofa",
    "escore qsofa",
    "quick sofa",
    "uti",
    "terapia intensiva",
    "sepse",
    "disfunção orgânica",
    "adultos",
  ],
};
