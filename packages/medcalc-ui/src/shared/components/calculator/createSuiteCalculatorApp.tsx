import type { CalculatorComponent } from "../../../registry/contracts";
import type { CalculatorSuiteMode } from "@medsuite/medcalc-core/shared/clinical/index";

import { SuiteCalculatorApp } from "./SuiteCalculatorApp";
import type { SimpleCalculatorField } from "@medsuite/medcalc-presentation";

export function createSuiteCalculatorApp(
  modes: readonly CalculatorSuiteMode<CalculatorComponent>[],
  transferTargets?: Readonly<Record<string, readonly SimpleCalculatorField[]>>,
): CalculatorComponent {
  return function CalculatorSuite({ tool, onToolChange }) {
    return (
      <SuiteCalculatorApp
        modes={modes}
        tool={tool}
        onToolChange={onToolChange}
        {...(transferTargets ? { transferTargets } : {})}
      />
    );
  };
}
