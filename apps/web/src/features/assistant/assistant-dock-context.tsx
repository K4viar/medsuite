import { MessageCircle, X } from "lucide-react";
import {
  createContext,
  startTransition,
  type ReactNode,
  useContext,
  useMemo,
  useState,
  ViewTransition,
} from "react";
import { useAccessScope } from "../../lib/access-scope";
import { canAnimateViewTransition } from "../../lib/view-transitions";
import { AssistantChatPanel, type AssistantChatScope } from "./assistant-chat-panel";

type DockState =
  { mode: "closed" } | { mode: "open" | "shrunken"; scope: AssistantChatScope; instance: number };

interface AssistantDockControls {
  state: DockState;
  open: (scope?: AssistantChatScope) => void;
  toggle: (scope?: AssistantChatScope) => void;
  shrink: () => void;
  close: () => void;
}

const DockContext = createContext<AssistantDockControls | null>(null);

export function useAssistantDock() {
  const context = useContext(DockContext);
  if (!context) throw new Error("Assistente Clínico indisponível neste contexto.");
  return context;
}

function ScopedDockProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<DockState>({ mode: "closed" });
  const controls = useMemo<AssistantDockControls>(() => {
    const updateDock = (updater: (previous: DockState) => DockState, animateMorph: boolean) => {
      if (animateMorph && canAnimateViewTransition()) {
        startTransition(() => setState(updater));
        return;
      }
      setState(updater);
    };
    return {
      state,
      open: (scope) =>
        updateDock(
          (previous) =>
            scope || previous.mode === "closed"
              ? {
                  mode: "open",
                  scope: scope ?? {},
                  instance: previous.mode === "closed" ? 0 : previous.instance + 1,
                }
              : { ...previous, mode: "open" },
          !scope && state.mode === "shrunken",
        ),
      toggle: (scope) =>
        updateDock(
          (previous) =>
            scope || previous.mode === "closed"
              ? {
                  mode: "open",
                  scope: scope ?? {},
                  instance: previous.mode === "closed" ? 0 : previous.instance + 1,
                }
              : { ...previous, mode: previous.mode === "open" ? "shrunken" : "open" },
          !scope && state.mode !== "closed",
        ),
      shrink: () =>
        updateDock(
          (previous) => (previous.mode === "open" ? { ...previous, mode: "shrunken" } : previous),
          state.mode === "open",
        ),
      close: () => setState({ mode: "closed" }),
    };
  }, [state]);
  return <DockContext value={controls}>{children}</DockContext>;
}

export function AssistantDockProvider({ children }: { children: ReactNode }) {
  const { epoch } = useAccessScope();
  return <ScopedDockProvider key={epoch}>{children}</ScopedDockProvider>;
}

export function AssistantDock() {
  const { state, open, shrink, close } = useAssistantDock();
  if (state.mode === "closed") return null;
  return (
    <ViewTransition default="none" update="app-dock-morph">
      <aside
        aria-label="Painel do Assistente Clínico"
        className="app-dock fixed bottom-2 right-2 z-40 max-w-[calc(100vw-1rem)] overflow-hidden rounded-2xl border border-clinical-border bg-clinical-surface text-clinical-text shadow-2xl sm:bottom-4 sm:right-4"
      >
        {state.mode === "shrunken" && (
          <div className="flex items-center">
            <button
              type="button"
              className="flex min-h-11 items-center gap-2 px-4 text-sm font-semibold transition-colors duration-[var(--motion-duration-fast)] hover:bg-clinical-surface-subtle focus-visible:outline-2 focus-visible:-outline-offset-2"
              onClick={() => open()}
            >
              <MessageCircle size={17} /> Assistente Clínico
            </button>
            <button
              type="button"
              className="min-h-11 px-3 transition-colors duration-[var(--motion-duration-fast)] hover:bg-clinical-surface-subtle focus-visible:outline-2 focus-visible:-outline-offset-2"
              aria-label="Fechar"
              onClick={close}
            >
              <X size={16} />
            </button>
          </div>
        )}
        <div
          hidden={state.mode === "shrunken"}
          className="h-[min(74dvh,46rem)] w-[min(31rem,calc(100vw-1rem))]"
        >
          <AssistantChatPanel
            key={state.instance}
            scope={state.scope}
            onShrink={shrink}
            onClose={close}
          />
        </div>
      </aside>
    </ViewTransition>
  );
}
