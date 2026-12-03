import type { NewBallardInput } from "./schema";

// Ballard et al. (1991), Figure 1, and the author's Calculation Standard FAQ.
const zero: NewBallardInput = {
  postnatalHours: 10,
  posture: 0,
  squareWindow: 0,
  armRecoil: 0,
  poplitealAngle: 0,
  scarfSign: 0,
  heelToEar: 0,
  skin: 0,
  lanugo: 0,
  plantarSurface: 0,
  breast: 0,
  eyeEar: 0,
  genitals: 0,
};

export const earliest: NewBallardInput = {
  ...zero,
  squareWindow: -1,
  poplitealAngle: -1,
  scarfSign: -1,
  heelToEar: -1,
  skin: -1,
  plantarSurface: -2,
  breast: -1,
  eyeEar: -1,
  genitals: -1,
};

export const latest: NewBallardInput = {
  ...zero,
  posture: 4,
  squareWindow: 4,
  armRecoil: 4,
  poplitealAngle: 5,
  scarfSign: 4,
  heelToEar: 4,
  skin: 5,
  lanugo: 4,
  plantarSurface: 4,
  breast: 4,
  eyeEar: 4,
  genitals: 4,
};

export const maturityCases = [
  [{ ...earliest, lanugo: -1 }, -11, null],
  [earliest, -10, 20],
  [{ ...earliest, eyeEar: 0 }, -9, 20],
  [zero, 0, 24],
  [
    {
      ...zero,
      posture: 4,
      squareWindow: 4,
      armRecoil: 4,
      poplitealAngle: 5,
      scarfSign: 4,
      heelToEar: 4,
      skin: 2,
    },
    27,
    34,
  ],
  [{ ...latest, genitals: 3 }, 49, 43],
  [latest, 50, 44],
] satisfies [NewBallardInput, number, number | null][];
