import { useCallback, useState, type ChangeEvent } from "react";
import { createRoot } from "react-dom/client";
import { CalculatorNumberInput } from "../shared/components/calculator/CalculatorNumberInput";

const inputStyle = { fontWeight: 500 };

function NumberForm() {
  const [value, setValue] = useState("123,45");
  const [unit, setUnit] = useState("mL/min/1,73 m²");
  const changeUnit = useCallback((event: ChangeEvent<HTMLSelectElement>) => {
    setUnit(event.target.value);
  }, []);
  return (
    <>
      <select aria-label="Unidade" value={unit} onChange={changeUnit}>
        <option value="mL/min/1,73 m²">Longa</option>
        <option value="mg/dL">Curta</option>
        <option value="">Sem unidade</option>
      </select>
      <CalculatorNumberInput
        aria-label="Medida"
        value={value}
        onChange={setValue}
        unit={unit}
        size={location.hash === "#compact" ? "compact" : "default"}
        style={inputStyle}
      />
    </>
  );
}

const root = document.getElementById("root");
if (!root) throw new Error("Missing test root");
createRoot(root).render(<NumberForm />);
