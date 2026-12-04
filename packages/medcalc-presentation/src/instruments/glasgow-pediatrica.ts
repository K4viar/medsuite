type ComponentValue = number | "intubated" | "not-testable";

export interface PediatricGcsOption<TValue extends ComponentValue = ComponentValue> {
  value: TValue;
  label: string;
}

export const PEDIATRIC_GCS_EYE_OPTIONS = [
  { value: 4, label: "4 - espontânea" },
  { value: 3, label: "3 - ao som/à voz" },
  { value: 2, label: "2 - à pressão/estímulo doloroso" },
  { value: 1, label: "1 - nenhuma" },
  { value: "not-testable", label: "NT - não testável; documentar o impedimento" },
] as const satisfies readonly PediatricGcsOption[];

const PREVERBAL_VERBAL_OPTIONS = [
  { value: 5, label: "5 - balbucia/arrulha de modo habitual" },
  { value: 4, label: "4 - choro irritável" },
  { value: 3, label: "3 - chora em resposta à dor" },
  { value: 2, label: "2 - geme à dor" },
  { value: 1, label: "1 - nenhuma resposta" },
  { value: "intubated", label: "NT - intubado/traqueostomizado; documentar" },
  { value: "not-testable", label: "NT - não testável; documentar o impedimento" },
] as const satisfies readonly PediatricGcsOption[];

const VERBAL_VERBAL_OPTIONS = [
  { value: 5, label: "5 - orientada; palavras apropriadas para o desenvolvimento" },
  { value: 4, label: "4 - conversa confusa" },
  { value: 3, label: "3 - palavras inapropriadas" },
  { value: 2, label: "2 - palavras incompreensíveis ou sons inespecíficos" },
  { value: 1, label: "1 - nenhuma resposta" },
  { value: "intubated", label: "NT - intubado/traqueostomizado; documentar" },
  { value: "not-testable", label: "NT - não testável; documentar o impedimento" },
] as const satisfies readonly PediatricGcsOption[];

const PREVERBAL_MOTOR_OPTIONS = [
  { value: 6, label: "6 - movimentos espontâneos" },
  { value: 5, label: "5 - retira ao toque" },
  { value: 4, label: "4 - retira à dor" },
  { value: 3, label: "3 - flexão anormal" },
  { value: 2, label: "2 - extensão anormal" },
  { value: 1, label: "1 - nenhuma resposta" },
  { value: "not-testable", label: "NT - não testável; documentar o impedimento" },
] as const satisfies readonly PediatricGcsOption[];

const VERBAL_MOTOR_OPTIONS = [
  { value: 6, label: "6 - obedece comandos" },
  { value: 5, label: "5 - localiza a dor" },
  { value: 4, label: "4 - retira à dor" },
  { value: 3, label: "3 - flexão anormal" },
  { value: 2, label: "2 - extensão anormal" },
  { value: 1, label: "1 - nenhuma resposta" },
  { value: "not-testable", label: "NT - não testável; documentar o impedimento" },
] as const satisfies readonly PediatricGcsOption[];

export const PEDIATRIC_GCS_OPTIONS_BY_AGE = {
  infant: {
    verbal: PREVERBAL_VERBAL_OPTIONS,
    motor: PREVERBAL_MOTOR_OPTIONS,
  },
  child: {
    verbal: VERBAL_VERBAL_OPTIONS,
    motor: VERBAL_MOTOR_OPTIONS,
  },
} as const;
