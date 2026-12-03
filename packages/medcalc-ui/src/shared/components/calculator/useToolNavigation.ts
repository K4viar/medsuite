import { useCallback, useState } from "react";
import type { CalculatorAppProps } from "../../../registry/contracts";

export function useToolNavigation(onToolChange: CalculatorAppProps["onToolChange"]) {
  const [navigationError, setNavigationError] = useState("");
  const selectTool = useCallback(
    async (id: string) => {
      setNavigationError("");
      const opened = await openTool(onToolChange, id);
      if (!opened) {
        setNavigationError("Não foi possível abrir a ferramenta. Tente novamente.");
      }
      return opened;
    },
    [onToolChange],
  );
  return { selectTool, navigationError };
}

async function openTool(navigate: CalculatorAppProps["onToolChange"], id: string) {
  if (!navigate) return true;
  try {
    return (await navigate(id)) !== false;
  } catch {
    return false;
  }
}
