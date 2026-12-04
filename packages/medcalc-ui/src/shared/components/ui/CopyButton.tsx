import * as React from "react";
import { useState, useCallback, useEffect, useId, useRef } from "react";
import { Clipboard, Check } from "lucide-react";
import { calculatorInteractiveFocusClassName, calculatorToneStyles } from "../calculator/styles";
import { copyToClipboard } from "../../utils/clipboard";

type CopyButtonProps = {
  label?: string;
  iconOnly?: boolean;
  disabled?: boolean;
  className?: string;
  feedbackKey?: string;
} & ({ text: string; getText?: never } | { getText: () => string; text?: never });

const CopyButton: React.FC<CopyButtonProps> = ({
  getText,
  text,
  label = "Copiar",
  iconOnly = false,
  disabled = false,
  className = "",
  feedbackKey,
}) => {
  const [state, setState] = useState<"idle" | "pending" | "success" | "error">("idle");
  const isCopying = useRef(false);
  const isMounted = useRef(true);
  const resetTimer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const statusId = useId();
  const currentFeedbackKey = useRef(feedbackKey);

  useEffect(() => {
    isMounted.current = true;
    return () => {
      isMounted.current = false;
      if (resetTimer.current !== null) clearTimeout(resetTimer.current);
    };
  }, []);

  useEffect(() => {
    currentFeedbackKey.current = feedbackKey;
    if (resetTimer.current !== null) {
      clearTimeout(resetTimer.current);
      resetTimer.current = null;
    }
    if (!isCopying.current) setState("idle");
  }, [feedbackKey]);

  const handleClick = useCallback(async () => {
    if (disabled || isCopying.current) return;
    isCopying.current = true;
    const copiedFeedbackKey = currentFeedbackKey.current;
    if (resetTimer.current !== null) {
      clearTimeout(resetTimer.current);
      resetTimer.current = null;
    }
    setState("pending");
    const didCopy = await copyContent(getText ?? text);
    isCopying.current = false;
    if (!isMounted.current) return;
    if (copiedFeedbackKey !== currentFeedbackKey.current) {
      setState("idle");
      return;
    }
    setState(didCopy ? "success" : "error");
    if (didCopy) {
      resetTimer.current = setTimeout(() => {
        resetTimer.current = null;
        setState("idle");
      }, 2000);
    }
  }, [disabled, getText, text]);

  const isSuccess = state === "success";
  const isError = state === "error";
  const isPending = state === "pending";
  const actionLabel = isSuccess
    ? "Copiado!"
    : isError
      ? "Tentar novamente"
      : isPending
        ? "Copiando…"
        : label;
  const toneStyles = calculatorToneStyles[isSuccess ? "success" : isError ? "danger" : "sage"];
  const message = isSuccess
    ? "Copiado!"
    : isError
      ? "Não foi possível copiar. Tente novamente ou selecione o resultado e copie manualmente."
      : isPending
        ? "Copiando…"
        : "";

  return (
    <span className="inline-flex flex-col items-start gap-1">
      <button
        type="button"
        onClick={handleClick}
        title={iconOnly ? actionLabel : undefined}
        aria-label={actionLabel}
        aria-describedby={isError ? statusId : undefined}
        aria-disabled={isPending || disabled}
        aria-busy={isPending}
        className={`
          inline-flex min-h-11 min-w-11 items-center gap-1.5 rounded-xl border px-3 py-1.5 text-xs font-bold
          select-none outline-none transition-colors motion-reduce:transition-none aria-disabled:opacity-60
          ${calculatorInteractiveFocusClassName}
          ${isSuccess || isError ? toneStyles.metric : toneStyles.option}
          ${className}
        `}
      >
        {isSuccess ? (
          <Check aria-hidden="true" className="w-3.5 h-3.5 shrink-0" />
        ) : (
          <Clipboard aria-hidden="true" className="w-3.5 h-3.5 shrink-0" />
        )}
        {!iconOnly ? <span>{actionLabel}</span> : null}
      </button>
      <output
        id={statusId}
        aria-live="polite"
        aria-atomic="true"
        className={isError ? `max-w-48 rounded border p-1 text-xs ${toneStyles.note}` : "sr-only"}
      >
        {message}
      </output>
    </span>
  );
};

export default CopyButton;

async function copyContent(content: string | (() => string)): Promise<boolean> {
  try {
    return await copyToClipboard(typeof content === "function" ? content() : content);
  } catch {
    return false;
  }
}
