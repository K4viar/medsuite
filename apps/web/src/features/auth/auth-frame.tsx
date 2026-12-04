import { Panel } from "../../components/ui/primitives";

export function AuthFrame({
  icon,
  title,
  children,
}: {
  icon: React.ReactNode;
  title: string;
  children: React.ReactNode;
}) {
  return (
    <main className="flex min-h-dvh items-center justify-center bg-clinical-bg bg-[radial-gradient(ellipse_at_top,var(--clinical-surface-subtle),transparent_70%)] p-4 text-clinical-text">
      <Panel className="w-full max-w-md p-5 sm:p-8">
        <div className="mb-6 grid gap-4">
          <span className="inline-grid size-12 place-items-center rounded-xl bg-clinical-primary text-clinical-primary-foreground">
            {icon}
          </span>
          <div>
            <h1 className="text-2xl font-semibold tracking-tight text-clinical-text">{title}</h1>
            <p className="mt-1 text-sm text-clinical-muted">
              Pluma Health · Prontuário local criptografado
            </p>
          </div>
        </div>
        {children}
      </Panel>
    </main>
  );
}
