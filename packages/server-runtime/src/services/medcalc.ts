import {
  createNativeLeanEngineAdapter,
  PersistentLeanNativePool,
} from "@medsuite/medcalc-core/lean/native";
import type { NativeClinicalEngineAdapter } from "@medsuite/medcalc-core/lean/index";
import { Context, Effect, Layer } from "effect";

export class MedCalcService extends Context.Service<MedCalcService, NativeClinicalEngineAdapter>()(
  "@medsuite/MedCalcService",
) {}

export const MedCalcLive = Layer.effect(
  MedCalcService,
  Effect.acquireRelease(
    Effect.sync(() => createNativeLeanEngineAdapter(new PersistentLeanNativePool())),
    (adapter) => Effect.promise(() => adapter.dispose?.() ?? Promise.resolve()),
  ),
);
