import { useState } from "react";
import { createRoot } from "react-dom/client";
import {
  clearRecentCalculators,
  recordCalculatorOpened,
  toggleFavorite,
  useCalculatorPreferences,
} from "../shared/lib/calculatorPreferences";

function Preferences({ label }: { label: string }) {
  const { favorites, recent } = useCalculatorPreferences();
  return (
    <>
      <output aria-label={`Favoritas ${label}`}>{favorites.join(", ")}</output>
      <output aria-label={`Recentes ${label}`}>{recent.map(({ key }) => key).join(", ")}</output>
    </>
  );
}

function Screen({ label }: { label: string }) {
  const [mounted, setMounted] = useState(true);
  return (
    <>
      <button onClick={() => setMounted(!mounted)}>{label}</button>
      {mounted && <Preferences label={label} />}
    </>
  );
}

function complete(button: HTMLButtonElement, action: Promise<void>) {
  button.setAttribute("aria-busy", "true");
  void Promise.resolve(action).finally(() => {
    button.removeAttribute("aria-busy");
    button.dispatchEvent(new Event("settled"));
  });
}

const root = document.getElementById("root");
if (!root) throw new Error("Missing test root");
createRoot(root).render(
  <>
    <Screen label="principal" />
    <Screen label="secundária" />
    {["sofa/sofa", "sofa/qsofa", "removed"].map((key) => (
      <div key={key}>
        <button
          id={`favorita-${key}`}
          onClick={(event) => complete(event.currentTarget, toggleFavorite(key))}
        >
          Favoritar {key}
        </button>
        <button
          id={`abrir-${key}`}
          onClick={(event) => complete(event.currentTarget, recordCalculatorOpened(key))}
        >
          Abrir {key}
        </button>
      </div>
    ))}
    <button
      id="limpar"
      onClick={(event) => complete(event.currentTarget, clearRecentCalculators())}
    >
      Limpar recentes
    </button>
  </>,
);
