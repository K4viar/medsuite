import type { PrescriptionProposal, SafetyAlert } from "@medsuite/contracts";
import { keyedJsonItems } from "./keyed-json-items";

export type RxProposalCardProps = {
  proposal: PrescriptionProposal;
  onApprove?: (proposal: PrescriptionProposal) => void | Promise<void>;
  onDismiss?: (proposalId: string) => void;
  approving?: boolean;
  approved?: boolean;
  errorMessage?: string | null;
  className?: string;
  protocolTitle?: string;
  renderAudioReview?: (path: string) => React.ReactNode;
};

const alertLabels: Record<SafetyAlert["severity"], string> = {
  blocking: "Bloqueante",
  warning: "Atenção",
  info: "Informação",
};
const alertStyles: Record<SafetyAlert["severity"], string> = {
  blocking:
    "border-red-300 bg-red-50 text-red-950 dark:border-red-700 dark:bg-red-950 dark:text-red-100",
  warning:
    "border-amber-300 bg-amber-50 text-amber-950 dark:border-amber-700 dark:bg-amber-950 dark:text-amber-100",
  info: "border-sky-300 bg-sky-50 text-sky-950 dark:border-sky-700 dark:bg-sky-950 dark:text-sky-100",
};
const buttonClass =
  "min-h-11 rounded-lg border border-current px-3 py-2 text-sm font-semibold focus-visible:outline-2 focus-visible:outline-offset-2 disabled:opacity-60";
const number = new Intl.NumberFormat("pt-BR", { maximumSignificantDigits: 21 });

export function RxProposalCard({
  proposal,
  onApprove,
  onDismiss,
  approving,
  approved,
  errorMessage,
  className,
  protocolTitle,
  renderAudioReview,
}: RxProposalCardProps) {
  const isBlocked = proposal.blocked || proposal.alerts.some((a) => a.severity === "blocking");
  const blockingAlerts = proposal.alerts.filter((alert) => alert.severity === "blocking");
  const otherAlerts = proposal.alerts.filter((alert) => alert.severity !== "blocking");
  const { engineStamp } = proposal;

  return (
    <article
      className={`space-y-3 break-words rounded-xl border border-slate-300 bg-white p-4 text-slate-950 dark:border-slate-700 dark:bg-slate-900 dark:text-slate-100 ${className ?? ""}`}
      data-testid="rx-proposal-card"
      data-protocol-id={proposal.protocolId}
      data-rx-blocked={String(isBlocked)}
    >
      <header>
        <h3 className="font-semibold">{protocolTitle ?? `Protocolo ${proposal.protocolId}`}</h3>
        {renderAudioReview?.("protocolId")}
        <p className="mt-1 inline-block rounded-md bg-slate-100 px-2 py-1 text-xs dark:bg-slate-800">
          Motor {engineStamp.engine} · v{engineStamp.engineVersion}
          {engineStamp.calculatorVersion ? ` · Protocolo v${engineStamp.calculatorVersion}` : ""}
          {" · "}
          <time dateTime={engineStamp.computedAt}>
            {new Date(engineStamp.computedAt).toLocaleString("pt-BR")}
          </time>
        </p>
      </header>
      {isBlocked ? (
        <div
          role="alert"
          className={`rounded-lg border p-3 ${alertStyles.blocking}`}
          data-testid="rx-blocked-banner"
        >
          <p className="font-semibold">Emissão bloqueada por alerta de segurança</p>
          {blockingAlerts.length ? (
            <ul className="mt-1 list-disc space-y-1 ps-5 text-sm">
              {keyedJsonItems(blockingAlerts).map(({ item: alert, key }) => (
                <li key={key}>
                  {alert.message}
                  {alert.reference ? (
                    <a
                      className="ms-1 underline"
                      href={alert.reference}
                      target="_blank"
                      rel="noreferrer"
                      aria-label={`Fonte clínica para ${alert.message}`}
                    >
                      Fonte clínica
                    </a>
                  ) : null}
                </li>
              ))}
            </ul>
          ) : null}
        </div>
      ) : null}
      <ul
        aria-label="Medicamentos propostos"
        className="divide-y divide-slate-200 dark:divide-slate-700"
      >
        {keyedJsonItems(proposal.medications).map(({ item, key }, index) => (
          <li key={key} className="space-y-1 py-2">
            <p className="font-semibold">
              {item.dcb}{" "}
              {item.conditional ? (
                <span className="rounded border border-current px-1.5 py-0.5 text-xs">
                  Condicional
                </span>
              ) : null}{" "}
              {item.renameSus ? (
                <span className="rounded border border-current px-1.5 py-0.5 text-xs">
                  RENAME/SUS
                </span>
              ) : null}
            </p>
            {renderAudioReview?.(`medications.${index}`)}
            <dl className="grid grid-cols-2 gap-x-3 gap-y-1 text-sm sm:grid-cols-4">
              <div>
                <dt className="font-medium">Dose</dt>
                <dd>
                  {number.format(item.dose.value)} {item.dose.unit}
                </dd>
              </div>
              <div>
                <dt className="font-medium">Via</dt>
                <dd>{item.route}</dd>
              </div>
              <div>
                <dt className="font-medium">Frequência</dt>
                <dd>{item.frequency}</dd>
              </div>
              <div>
                <dt className="font-medium">Duração</dt>
                <dd>{item.duration}</dd>
              </div>
            </dl>
            {item.instructions ? <p className="text-sm">{item.instructions}</p> : null}
          </li>
        ))}
      </ul>
      {otherAlerts.length ? (
        <ul aria-label="Alertas de segurança" className="space-y-2">
          {keyedJsonItems(otherAlerts).map(({ item: alert, key }) => (
            <li
              key={key}
              className={`rounded-lg border p-2 text-sm ${alertStyles[alert.severity]}`}
            >
              <strong>{alertLabels[alert.severity]}</strong> · {alert.message}
            </li>
          ))}
        </ul>
      ) : null}
      {errorMessage ? <p role="alert">{errorMessage}</p> : null}
      <div className="flex flex-wrap gap-2">
        {!isBlocked ? (
          <button
            type="button"
            className={buttonClass}
            data-testid="rx-approve-button"
            disabled={approving || approved || !onApprove}
            onClick={() => onApprove?.(proposal)}
          >
            {approved ? "Prescrição aprovada" : approving ? "Aprovando…" : "Aprovar prescrição"}
          </button>
        ) : null}
        {onDismiss ? (
          <button
            type="button"
            className={buttonClass}
            onClick={() => onDismiss(proposal.proposalId)}
          >
            Dispensar proposta
          </button>
        ) : null}
      </div>
    </article>
  );
}
