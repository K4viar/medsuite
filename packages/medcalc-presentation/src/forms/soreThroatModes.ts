export const SORE_THROAT_LABELS = {
  centor: "Centor",
  mcisaac: "McIsaac",
  feverpain: "FeverPAIN",
} as const;

export const SORE_THROAT_MODES = [
  { value: "centor", label: SORE_THROAT_LABELS.centor },
  { value: "mcisaac", label: SORE_THROAT_LABELS.mcisaac },
  { value: "feverpain", label: SORE_THROAT_LABELS.feverpain },
] as const;
