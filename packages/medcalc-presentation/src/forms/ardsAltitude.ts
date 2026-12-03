import type { SimpleCalculatorField } from "../index";
import type { SchemaFormOptions } from "../index";

export const ardsAltitudeFields: SimpleCalculatorField[] = [
  {
    kind: "number",
    name: "altitudeMeters",
    label: "Altitude do local (opcional)",
    placeholder: "1500",
    unit: "m",
  },
  {
    kind: "number",
    name: "barometricPressureMmHg",
    label: "Pressão barométrica local (opcional)",
    placeholder: "632",
    helper:
      "Acima de 1.000 m, a faixa de oxigenação é provisória até informar a pressão barométrica local.",
    min: 300,
    max: 760,
    step: 1,
    unit: "mmHg",
  },
];

export const ardsAltitudeFormOptions: SchemaFormOptions = {
  optionalFields: ["altitudeMeters", "barometricPressureMmHg"],
  mapInput: ({ altitudeMeters, barometricPressureMmHg, ...required }) => ({
    ...required,
    ...(altitudeMeters === undefined ? {} : { altitudeMeters }),
    ...(barometricPressureMmHg === undefined ? {} : { barometricPressureMmHg }),
  }),
};
