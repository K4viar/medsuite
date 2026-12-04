import { infections } from "./infections";
import { general } from "./general";
import { referenceProtocols } from "./reference";

export type { Drug } from "./legacy";
export const catalog = [
  ...infections,
  ...general,
  ...referenceProtocols.map((protocol) => ({
    protocol,
    drugs: [],
    review: "Protocolo disponível para consulta. Emissão bloqueada até aprovação clínica humana.",
  })),
];
