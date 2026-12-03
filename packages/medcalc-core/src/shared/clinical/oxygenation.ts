export function isValidFio2Input(value: number): boolean {
  return (value >= 0.21 && value <= 1) || (value >= 21 && value <= 100);
}
