import type { CalculatorMetadata } from "../../../registry/contracts";

import { metadata as pecarn } from "./pecarn-head-trauma/metadata";

export const metadata: CalculatorMetadata = {
  id: "trauma-imaging-rules",
  name: "Regras de imagem no trauma",
  category: "emergency-trauma",
  description:
    "PECARN, Canadian CT Head, Canadian C-Spine, NEXUS, Ottawa Ankle e Ottawa Knee para suporte de imagem",
  version: "2.0.0",
  references: [
    "Stiell IG, et al. Lancet. 2001;357(9266):1391-1396. DOI: 10.1016/S0140-6736(00)04561-X",
    "Stiell IG, et al. JAMA. 2001;286(15):1841-1848. DOI: 10.1001/jama.286.15.1841",
    "Hoffman JR, et al. N Engl J Med. 2000;343(2):94-99. DOI: 10.1056/NEJM200007133430203",
    "Stiell IG, et al. Ann Emerg Med. 1992;21(4):384-390. DOI: 10.1016/S0196-0644(05)82656-3",
    "Stiell IG, et al. Ann Emerg Med. 1995;26(4):405-413. DOI: 10.1016/S0196-0644(95)70106-0",
    "NSW Agency for Clinical Innovation. Ottawa ankle and knee rules (adult). 2023. https://aci.health.nsw.gov.au/ecat/appendices/ottawa-ankle-adult",
    "Secretaria de Estado da Saúde do Espírito Santo. Atendimento de Urgência ao Paciente Vítima de Trauma. https://saude.es.gov.br/Media/sesa/Protocolo/Diretriz%20Trauma.pdf",
    ...pecarn.references,
  ],
  tools: [
    {
      id: "canadian-ct-head",
      name: "Canadian CT Head",
      description:
        "Regra de apoio à indicação de TC no trauma craniano menor, conforme critérios de elegibilidade.",
      tags: ["CT Head", "CCHR", "tc cranio"],
      selection: "canadian-ct-head",
    },
    {
      id: "canadian-c-spine",
      name: "Canadian C-Spine",
      description:
        "Regra de avaliação de imagem cervical após trauma, conforme critérios de elegibilidade.",
      tags: ["C-Spine", "CCR", "cervical"],
      selection: "canadian-c-spine",
    },
    {
      id: "nexus-c-spine",
      name: "NEXUS cervical",
      description: "Critérios NEXUS para imagem cervical após trauma.",
      tags: ["NEXUS", "cervical"],
      selection: "nexus-c-spine",
    },
    {
      id: "ottawa-ankle",
      name: "Ottawa — tornozelo e pé",
      description: "Regra de Ottawa para imagem após lesão de tornozelo ou mediopé.",
      tags: ["Ottawa ankle", "tornozelo", "pé"],
      selection: "ottawa-ankle",
    },
    {
      id: "ottawa-knee",
      name: "Ottawa — joelho",
      description: "Indicação de radiografia em adultos com trauma contuso agudo do joelho.",
      tags: ["Ottawa knee", "joelho"],
      selection: "ottawa-knee",
    },
    {
      id: pecarn.id,
      name: pecarn.name,
      description: pecarn.description,
      tags: pecarn.tags,
      references: pecarn.references,
      version: pecarn.version,
      selection: pecarn.id,
    },
  ],
  tags: ["trauma", "imagem", "tc", "cervical", "ottawa", "nexus", "emergência"],
};
