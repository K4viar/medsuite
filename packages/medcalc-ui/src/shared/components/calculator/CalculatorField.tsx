import * as React from "react";
import { useId } from "react";

import { CalculatorFieldLabelContext } from "./fieldContext";

import {
  calculatorErrorClassName,
  calculatorHelperClassName,
  calculatorLabelClassName,
  calculatorLegendClassName,
  cx,
} from "./styles";

interface FieldControlAttributes {
  id: string;
  "aria-describedby": string | undefined;
  "aria-invalid": true | undefined;
}

interface CalculatorFieldProps {
  inputId?: string;
  describedBy?: string;
  isInvalid?: boolean;
  renderControl?: (attributes: FieldControlAttributes) => React.ReactNode;
  children?: React.ReactNode;
  className?: string;
  label?: React.ReactNode;
  helper?: React.ReactNode;
  error?: React.ReactNode;
  htmlFor?: string;
  legend?: React.ReactNode;
  action?: React.ReactNode;
  as?: "div" | "fieldset";
  onBlur?: React.FocusEventHandler<HTMLElement>;
}

const FORM_CONTROL_TAGS = new Set(["input", "select", "textarea"]);

interface ControlElementProps {
  id?: string;
  children?: React.ReactNode;
  "aria-describedby"?: string;
  "aria-invalid"?: string;
}

function mergeDescribedBy(existing: unknown, additions: string[]): string | undefined {
  const existingIds = typeof existing === "string" ? existing.split(/\s+/).filter(Boolean) : [];
  const ids = [...existingIds, ...additions].filter((id, index, all) => all.indexOf(id) === index);
  return ids.length > 0 ? ids.join(" ") : undefined;
}

function findControlId(node: React.ReactNode): string | undefined {
  if (!React.isValidElement<ControlElementProps>(node)) return undefined;
  const element = node;

  if (typeof element.type === "string" && FORM_CONTROL_TAGS.has(element.type)) {
    const id = element.props.id;
    if (typeof id === "string" && id.length > 0) return id;
  }

  if (typeof element.type !== "string") {
    const id = element.props.id;
    if (typeof id === "string" && id.length > 0) return id;
  }

  for (const child of React.Children.toArray(element.props.children)) {
    const controlId = findControlId(child);
    if (controlId) return controlId;
  }

  return undefined;
}

function injectControlAttributes(
  node: React.ReactNode,
  targetId: string,
  describedByIds: string[],
  hasError: boolean,
): React.ReactNode {
  if (!React.isValidElement<ControlElementProps>(node)) return node;
  const element = node;

  if (typeof element.type === "string" && FORM_CONTROL_TAGS.has(element.type)) {
    const nextProps: ControlElementProps = {};
    if (!element.props.id) nextProps.id = targetId;

    const describedBy = mergeDescribedBy(element.props["aria-describedby"], describedByIds);
    if (describedBy) nextProps["aria-describedby"] = describedBy;
    if (hasError) nextProps["aria-invalid"] = "true";

    return Object.keys(nextProps).length > 0 ? React.cloneElement(element, nextProps) : element;
  }

  if (typeof element.type !== "string" && element.props.id === targetId) {
    const nextProps: ControlElementProps = {};
    const describedBy = mergeDescribedBy(element.props["aria-describedby"], describedByIds);
    if (describedBy) nextProps["aria-describedby"] = describedBy;
    if (hasError) nextProps["aria-invalid"] = "true";

    return Object.keys(nextProps).length > 0 ? React.cloneElement(element, nextProps) : element;
  }

  const children = React.Children.toArray(element.props.children);
  if (children.length === 0) return element;

  let didInject = false;
  const nextChildren = children.map((child) => {
    if (didInject) return child;

    if (findControlId(child) === targetId) {
      didInject = true;
      return injectControlAttributes(child, targetId, describedByIds, hasError);
    }

    const nextChild = injectControlAttributes(child, targetId, describedByIds, hasError);
    if (nextChild !== child) {
      didInject = true;
    }
    return nextChild;
  });

  return didInject ? React.cloneElement(element, undefined, ...nextChildren) : element;
}

export function CalculatorField({
  action,
  as,
  children,
  className,
  error,
  describedBy,
  inputId,
  isInvalid = Boolean(error),
  renderControl,
  helper,
  htmlFor,
  label,
  legend,
  onBlur,
}: CalculatorFieldProps) {
  const generatedId = useId();
  const helperId = `${generatedId}-helper`;
  const errorId = `${generatedId}-error`;
  const describedByIds = [helper ? helperId : null, error ? errorId : null].filter(
    (id): id is string => Boolean(id),
  );
  const descriptionIds = mergeDescribedBy(describedBy, describedByIds);
  const resolvedControlId = inputId ?? htmlFor ?? findControlId(children) ?? generatedId;
  const content = renderControl
    ? renderControl({
        id: resolvedControlId,
        "aria-describedby": descriptionIds,
        "aria-invalid": isInvalid || undefined,
      })
    : (as === "fieldset" && inputId !== undefined) || !React.isValidElement(children)
      ? children
      : injectControlAttributes(
          children,
          resolvedControlId,
          descriptionIds?.split(" ") ?? [],
          isInvalid,
        );

  if (as === "fieldset") {
    return (
      <fieldset
        id={inputId}
        className={cx("min-w-0", className)}
        onBlur={onBlur}
        aria-describedby={descriptionIds}
        aria-invalid={isInvalid || undefined}
      >
        {legend ? <legend className={calculatorLegendClassName}>{legend}</legend> : null}
        {action ? <div className="mb-1 flex justify-end">{action}</div> : null}
        {content}
        {helper ? (
          <p id={helperId} className={calculatorHelperClassName}>
            {helper}
          </p>
        ) : null}
        {error ? (
          <p id={errorId} role="alert" aria-atomic="true" className={calculatorErrorClassName}>
            {error}
          </p>
        ) : null}
      </fieldset>
    );
  }

  return (
    <div className={cx("min-w-0", className)} onBlur={onBlur}>
      {(label || action) && (
        <div className="mb-1 flex items-end justify-between gap-2">
          <div className="min-w-0 flex-1">
            {label ? (
              <label htmlFor={resolvedControlId} className={calculatorLabelClassName}>
                {label}
              </label>
            ) : null}
          </div>
          {action ? <div className="shrink-0">{action}</div> : null}
        </div>
      )}
      <CalculatorFieldLabelContext value={typeof label === "string" ? label : undefined}>
        {content}
      </CalculatorFieldLabelContext>
      {helper ? (
        <p id={helperId} className={calculatorHelperClassName}>
          {helper}
        </p>
      ) : null}
      {error ? (
        <p id={errorId} role="alert" aria-atomic="true" className={calculatorErrorClassName}>
          {error}
        </p>
      ) : null}
    </div>
  );
}
