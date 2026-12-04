import { createContext } from "react";
import type { CalculatorAppProps } from "../registry/contracts";

export const PatientTransferNavigation =
  createContext<CalculatorAppProps["onToolChange"]>(undefined);
