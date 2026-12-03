import { useCallback, useState } from "react";
import { createRoot } from "react-dom/client";
import { CalculatorDateInput } from "../shared/components/calculator/CalculatorDateInput";
import { CalculatorDateTimeInput } from "../shared/components/calculator/CalculatorDateTimeInput";

function DateForm() {
  const [date, setDate] = useState({ draft: "", confirmed: "" });
  const Picker = location.hash === "#date-time" ? CalculatorDateTimeInput : CalculatorDateInput;
  const edit = useCallback((draft: string) => {
    setDate((current) => ({ ...current, draft }));
  }, []);
  const confirm = useCallback(() => {
    setDate((current) => ({ ...current, confirmed: current.draft }));
  }, []);
  return (
    <>
      <Picker label="Data" value={date.draft} onChange={edit} onBlur={confirm} />
      <output aria-label="Data confirmada">{date.confirmed}</output>
    </>
  );
}

const root = document.getElementById("root");
if (!root) throw new Error("Missing test root");
createRoot(root).render(<DateForm />);
