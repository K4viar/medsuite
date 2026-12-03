import { createSuiteCalculatorApp } from "../../../shared/components/calculator/index";

import { suiteModes } from "./modes";
import { patientTransferTargets } from "./patientTransferTargets";

const App = createSuiteCalculatorApp(suiteModes, patientTransferTargets);

export default App;
