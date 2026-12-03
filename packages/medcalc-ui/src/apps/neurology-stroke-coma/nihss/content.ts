import type { StimulusType } from "./PatientMode";

export const NIHSS_STIMULUS_ACTIONS: {
  stimulus: StimulusType;
  title: string;
  caption: string;
  icon: "image" | "eye" | "type";
}[] = [
  {
    stimulus: "scene",
    title: "Cena",
    caption: "Descrição espontânea da cena clínica",
    icon: "image",
  },
  {
    stimulus: "objects",
    title: "Objetos",
    caption: "Nomeação das figuras do estímulo clínico",
    icon: "eye",
  },
  {
    stimulus: "reading-card",
    title: "Leitura",
    caption: "Cartão PT-BR para leitura em voz alta",
    icon: "type",
  },
];
