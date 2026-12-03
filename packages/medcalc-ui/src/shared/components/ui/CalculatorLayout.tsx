import * as React from "react";
import { Link, useRouterState } from "@tanstack/react-router";
import { Calculator, ChevronLeft } from "lucide-react";
import type { HubReturn } from "../../../registry/searchParams";
import {
  CalculatorQuickSearch,
  type QuickSearchDestination,
} from "../../../components/CalculatorQuickSearch";

export interface CalculatorLayoutProps {
  children: React.ReactNode;
  title: string;
  subtitle: string;
  version: string;
  logoUrl?: string;
  hubReturn?: HubReturn | undefined;
  onQuickSearchSelect?: ((destination: QuickSearchDestination) => boolean) | undefined;
  actions?: React.ReactNode;
}

const CalculatorLayout: React.FC<CalculatorLayoutProps> = ({
  children,
  title,
  subtitle,
  version,
  logoUrl,
  hubReturn,
  onQuickSearchSelect,
  actions,
}) => {
  const hubFocusId = useRouterState({ select: (state) => state.location.state.hubFocusId });
  return (
    <div className="mx-auto max-w-[1400px] pb-3 font-sans text-clinical-text">
      <header className="mb-2 grid grid-cols-[minmax(0,1fr)_auto] items-center gap-x-2 gap-y-1 sm:grid-cols-[auto_minmax(0,1fr)_auto] print:block print:border-b print:border-clinical-border print:pb-2">
        <Link
          to="/calculators"
          search={hubReturn?.search ?? {}}
          state={{ hubReturn, hubFocusId }}
          className="inline-flex min-h-11 items-center gap-1 justify-self-start rounded-xl px-1 text-sm font-semibold text-clinical-muted hover:text-clinical-text print:hidden"
        >
          <ChevronLeft className="h-5 w-5 shrink-0" aria-hidden="true" />
          Catálogo
        </Link>
        <div className="col-span-2 row-start-2 flex min-w-0 items-center gap-2 sm:col-span-1 sm:row-start-1">
          <div className="flex size-9 shrink-0 items-center justify-center overflow-hidden rounded-xl border border-clinical-border bg-clinical-surface p-1 text-sage-800 dark:text-sage-200 print:hidden">
            {logoUrl ? (
              <img src={logoUrl} alt="" className="h-full w-full object-contain" />
            ) : (
              <Calculator className="size-5" aria-hidden="true" />
            )}
          </div>
          <div className="min-w-0">
            <h1
              id="calculator-title"
              tabIndex={-1}
              className="break-words text-base font-black leading-tight tracking-tight text-clinical-text sm:text-lg"
            >
              {title}
            </h1>
            <p className="mt-0.5 text-xs text-clinical-muted">{subtitle}</p>
            <p className="mt-0.5 hidden text-xs text-clinical-muted print:block">
              MedCalc • versão {version}
            </p>
          </div>
        </div>
        <div className="col-start-2 row-start-1 flex items-center justify-end gap-1 sm:col-start-3 sm:gap-2 print:hidden">
          {actions}
          <CalculatorQuickSearch hubReturn={hubReturn} onSelectDestination={onQuickSearchSelect} />
        </div>
      </header>

      <div id="calculator-content">{children}</div>

      <footer className="mt-4 flex flex-wrap items-center justify-center gap-x-4 border-t border-[var(--clinical-border)] py-2 text-clinical-muted">
        <p className="text-xs font-medium">
          MedCalc • versão {version} • Apoio à avaliação clínica
        </p>
        <a href="#references" className="inline-block min-h-11 py-3 text-xs underline print:hidden">
          Método e referências
        </a>
        <Link
          to="/calculators/about"
          state={{ hubReturn, hubFocusId, hubAboutSearch: hubReturn?.search }}
          className="inline-block min-h-11 py-3 text-xs underline print:hidden"
        >
          Sobre e privacidade
        </Link>
      </footer>
    </div>
  );
};

export default CalculatorLayout;
