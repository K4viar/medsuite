const nindsExam =
  "https://www.ninds.nih.gov/sites/default/files/2025-03/KnowStroke_NIHStrokeScale_March2025_508c.pdf";

export const nihssStimuli = {
  scene: {
    title: "Descrição de cena",
    subtitle: "Peça ao paciente para descrever tudo o que está acontecendo na imagem.",
    url: `${nindsExam}#page=10`,
  },
  objects: {
    title: "Nomeação de objetos",
    subtitle: "Peça ao paciente para nomear cada figura mostrada.",
    url: `${nindsExam}#page=11`,
  },
  "reading-card": {
    title: "Cartão de leitura",
    subtitle:
      "Peça ao paciente para ler as sentenças em voz alta. Cartão do Ministério da Saúde, 2020, figura 4.",
    alt: "Sentenças para leitura em português brasileiro",
    width: 1600,
    height: 1200,
  },
};

export type StimulusType = keyof typeof nihssStimuli;
