export function propertyBudget(defaultRuns: number, milliseconds = 500) {
  const runs = process.env.MEDSUITE_PBT_RUNS;
  const numRuns = Number(runs ?? defaultRuns);
  const seed = process.env.MEDSUITE_PBT_SEED;
  if (!Number.isSafeInteger(numRuns) || numRuns < 1)
    throw new Error("MEDSUITE_PBT_RUNS must be a positive integer");
  if (seed !== undefined && (!seed.trim() || !Number.isSafeInteger(Number(seed))))
    throw new Error("MEDSUITE_PBT_SEED must be an integer");
  return {
    numRuns,
    ...(runs === undefined ? { interruptAfterTimeLimit: milliseconds } : {}),
    ...(seed === undefined ? {} : { seed: Number(seed) }),
  };
}
