import { Result, Schema, SchemaAST, SchemaIssue } from "effect";
import type { FormInputIssue } from "./formInputResult";

type ValidationIssue = FormInputIssue & { displayMessage: string };
const reviewValue = "revise o valor informado.";
const selectValue = "selecione um valor aceito pelo instrumento.";
const booleanCriterion =
  "a resposta informada está fora dos critérios aceitos por este instrumento.";
const integerCheckId = "effect/schema/isInt";

function receivedType(value: unknown) {
  if (value === null) return "null";
  if (Array.isArray(value)) return "array";
  if (Number.isNaN(value)) return "NaN";
  return typeof value;
}

function expectedType(ast: SchemaAST.AST | undefined) {
  switch (ast?._tag) {
    case "Objects":
      return "object";
    case "Arrays":
      return "array";
    default:
      return ast?._tag.toLowerCase() ?? "unknown";
  }
}

const parseOptions = { errors: "all", reportInput: true } as const;
const blockingCodes = new Set([
  "invalid_type",
  "invalid_value",
  "invalid_union",
  "unrecognized_keys",
]);

function displayConstraintIssues(issue: SchemaIssue.Composite, path: string[]) {
  const { ast, input, issues } = issue;
  const fractional = issues.findIndex(
    (part) =>
      part._tag === "Filter" &&
      part.filter.annotations?.representation?.id === integerCheckId &&
      !Number.isInteger(part.input),
  );
  const relevant = fractional < 0 ? issues : issues.slice(0, fractional + 1);
  const current = relevant.flatMap((part) => leafIssues(part, path, ast));
  if (
    ast._tag !== "Objects" ||
    !ast.checks ||
    issue.issues.some((part) => part._tag === "Filter") ||
    current.some(({ code }) => blockingCodes.has(code))
  )
    return current;

  const struct = Schema.make<Schema.Decoder<unknown>>(ast);
  const decoded = Schema.decodeUnknownResult(struct, { disableChecks: true })(input);
  if (Result.isFailure(decoded)) return current;
  const check = Schema.decodeUnknownResult(Schema.Unknown.check(...ast.checks), parseOptions);
  const checked = check(decoded.success);
  return Result.isFailure(checked)
    ? [...current, ...leafIssues(checked.failure.issue, path)]
    : current;
}

function leafIssues(
  issue: SchemaIssue.Issue,
  path: string[],
  ast?: SchemaAST.AST,
): ValidationIssue[] {
  const result = (
    code: string,
    message: string,
    displayMessage = reviewValue,
  ): ValidationIssue[] => [{ path, code, message, displayMessage }];
  switch (issue._tag) {
    case "Pointer": {
      const [key] = issue.path;
      const field =
        ast?._tag === "Objects"
          ? ast.propertySignatures.find((signature) => signature.name === key)?.type
          : undefined;
      return leafIssues(issue.issue, [...path, ...issue.path.map(String)], field);
    }
    case "Composite":
      return displayConstraintIssues(issue, path);
    case "Encoding":
      return leafIssues(issue.issue, path, ast);
    case "AnyOf": {
      const discriminator = issue.ast.annotations?.["formDiscriminator"];
      if (typeof discriminator === "string") {
        if (issue.issues.length === 1)
          return issue.issues.flatMap((part) => leafIssues(part, path));
        return [
          {
            path: [...path, discriminator],
            code: "invalid_union",
            message: "Invalid input",
            displayMessage: selectValue,
          },
        ];
      }
      const candidates = issue.ast.types;
      const [first, next] = candidates;
      const optional = candidates.length === 2 && next?._tag === "Undefined";
      if (optional) {
        if (issue.issues.length > 0)
          return issue.issues.flatMap((part) => leafIssues(part, path, first));
        if (first?._tag === "Literal")
          return leafIssues(
            new SchemaIssue.InvalidType(first, issue.input, { reportInput: true }),
            path,
          );
        if (first?._tag !== "Union")
          return result(
            "invalid_type",
            `Invalid input: expected ${expectedType(first)}, received ${receivedType(issue.input)}`,
          );
      }
      const union = optional && first?._tag === "Union" ? first : issue.ast;
      const numericalChoices = union.annotations?.["formLiteralValues"] === true;
      const members = union.types;
      if (
        members.every(
          (member): member is SchemaAST.Literal =>
            member._tag === "Literal" &&
            (typeof member.literal === "string" ||
              (numericalChoices && typeof member.literal === "number")),
        )
      ) {
        const literals = members.map((member) => member.literal);
        const values = numericalChoices
          ? literals
          : Object.keys(Object.fromEntries(literals.map((literal) => [String(literal), true])));
        return result(
          "invalid_value",
          `Invalid option: expected one of ${values.map((value) => JSON.stringify(value)).join("|")}`,
          selectValue,
        );
      }
      if (issue.issues.length === 1) {
        const branch = leafIssues(issue.issues[0]!, path);
        if (branch.every(({ code }) => code === "too_big" || code === "too_small")) {
          return branch;
        }
      }
      return result("invalid_union", "Invalid input", selectValue);
    }
    case "Filter": {
      const { representation, message } = issue.filter.annotations ?? {};
      const id = representation?.id;
      if (id === integerCheckId) {
        if (typeof issue.input === "number" && Number.isInteger(issue.input)) {
          return issue.input > 0
            ? result("too_big", `Too big: expected int to be <=${Number.MAX_SAFE_INTEGER}`)
            : result("too_small", `Too small: expected int to be >=${Number.MIN_SAFE_INTEGER}`);
        }
        return result(
          "invalid_type",
          "Invalid input: expected int, received number",
          "informe um número inteiro.",
        );
      }
      if (id === "effect/schema/isFinite")
        return result("invalid_type", "Invalid input: expected number, received number");
      const payload = representation?.payload;
      if (
        typeof payload === "object" &&
        payload !== null &&
        (id === "effect/schema/isGreaterThan" || id === "effect/schema/isGreaterThanOrEqualTo")
      ) {
        const limit =
          "minimum" in payload
            ? payload.minimum
            : "exclusiveMinimum" in payload
              ? payload.exclusiveMinimum
              : undefined;
        const inclusive = id === "effect/schema/isGreaterThanOrEqualTo";
        if (typeof limit !== "number") return result("invalid_input", "Invalid input");
        return result(
          "too_small",
          typeof message === "string"
            ? message
            : `Too small: expected number to be >${inclusive ? "=" : ""}${limit}`,
          `informe um valor ${inclusive ? "maior ou igual a" : "maior que"} ${limit}.`,
        );
      }
      if (
        typeof payload === "object" &&
        payload !== null &&
        (id === "effect/schema/isLessThan" || id === "effect/schema/isLessThanOrEqualTo")
      ) {
        const limit =
          "maximum" in payload
            ? payload.maximum
            : "exclusiveMaximum" in payload
              ? payload.exclusiveMaximum
              : undefined;
        const inclusive = id === "effect/schema/isLessThanOrEqualTo";
        if (typeof limit !== "number") return result("invalid_input", "Invalid input");
        return result(
          "too_big",
          typeof message === "string"
            ? message
            : `Too big: expected number to be <${inclusive ? "=" : ""}${limit}`,
          `informe um valor ${inclusive ? "menor ou igual a" : "menor que"} ${limit}.`,
        );
      }
      if (!id || id === "effect/schema/isPattern") {
        const custom = SchemaIssue.defaultCheckHook(issue);
        if (custom)
          return result(id ? "invalid_format" : "custom", custom, id ? reviewValue : custom);
        if (!id) {
          const detail = issue.issue;
          return detail._tag === "Composite"
            ? detail.issues.flatMap((part) => leafIssues(part, path, detail.ast))
            : leafIssues(detail, path, ast);
        }
      }
      return result(
        "invalid_input",
        typeof message === "string" ? message : SchemaIssue.makeFormatterDefault()(issue),
      );
    }
    case "InvalidType":
      if (issue.ast._tag === "Union")
        return leafIssues(new SchemaIssue.AnyOf(issue.ast, [], issue.input, parseOptions), path);
      if (issue.ast._tag === "Literal") {
        const value = issue.ast.literal;
        return result(
          "invalid_value",
          `Invalid input: expected ${JSON.stringify(value)}`,
          typeof value === "boolean" ? booleanCriterion : selectValue,
        );
      }
      return result(
        "invalid_type",
        `Invalid input: expected ${expectedType(issue.ast)}, received ${receivedType(issue.input)}`,
      );
    case "MissingKey":
      if (ast && (ast._tag === "Union" || ast._tag === "Literal"))
        return leafIssues(new SchemaIssue.InvalidType(ast, undefined), path);
      return result(
        "invalid_type",
        `Invalid input: expected ${expectedType(ast)}, received undefined`,
      );
    case "UnexpectedKey":
      return result("unrecognized_keys", SchemaIssue.defaultLeafHook(issue));
    case "InvalidValue": {
      const message = issue.annotations?.message;
      return typeof message === "string"
        ? result("custom", message, message)
        : result("invalid_input", "Invalid input");
    }
    default:
      return result("invalid_input", "Invalid input");
  }
}

export function formValidationIssues(issue: SchemaIssue.Issue) {
  return leafIssues(issue, []);
}
