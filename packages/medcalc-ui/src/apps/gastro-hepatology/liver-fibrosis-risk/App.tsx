import type { CalculatorAppProps } from "../../../registry/contracts";
import { SuiteCalculatorApp } from "../../../shared/components/calculator/index";

import { suiteModes } from "./modes";
import { patientTransferTargets } from "./patientTransferTargets";

export default function App({ tool, onToolChange }: CalculatorAppProps) {
  return (
    <SuiteCalculatorApp
      modes={suiteModes}
      transferTargets={patientTransferTargets}
      tool={tool}
      onToolChange={onToolChange}
      notice="Escolha a via clínica ao usar o FIB-4. O NFS permanece disponível como instrumento histórico para MASLD/DHEM."
    />
  );
}
