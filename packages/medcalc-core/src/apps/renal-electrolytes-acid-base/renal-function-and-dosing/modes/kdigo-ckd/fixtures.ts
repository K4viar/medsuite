// KDIGO 2024 Tables 2–3 and the Prognosis of CKD grid.
export const gfrCases = [
  [14.9, "G5"],
  [15, "G4"],
  [15.1, "G4"],
  [29.9, "G4"],
  [30, "G3b"],
  [30.1, "G3b"],
  [44.9, "G3b"],
  [45, "G3a"],
  [45.1, "G3a"],
  [59.9, "G3a"],
  [60, "G2"],
  [60.1, "G2"],
  [89.9, "G2"],
  [90, "G1"],
  [90.1, "G1"],
] satisfies [number, string][];

export const albuminuriaCases = [
  [29.9, "A1", "moderate"],
  [30, "A2", "high"],
  [30.1, "A2", "high"],
  [299.9, "A2", "high"],
  [300, "A2", "high"],
  [300.1, "A3", "very-high"],
] satisfies [number, string, string][];
