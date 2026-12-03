import argparse
import collections
import itertools
import json
import math
import subprocess
from pathlib import Path

from jsonschema import Draft202012Validator


def sample(schema, level):
    if isinstance(schema, bool):
        return None
    if "const" in schema:
        return schema["const"]
    if schema.get("enum"):
        values = schema["enum"]
        return values[min(level, len(values) - 1)]
    alternatives = schema.get("oneOf") or schema.get("anyOf")
    base = {**schema}
    if alternatives:
        base.pop("oneOf", None)
        base.pop("anyOf", None)
        choice = alternatives[min(level, len(alternatives) - 1)]
        if "properties" in base or "properties" in choice:
            choice = {**choice, "properties": {**base.get("properties", {}), **choice.get("properties", {})},
                      "required": sorted(set(base.get("required", []) + choice.get("required", [])))}
        return sample({**base, **choice}, level)
    kind = schema.get("type")
    if isinstance(kind, list):
        kind = next((x for x in kind if x != "null"), "null")
    if kind == "object" or "properties" in schema:
        fields = schema.get("properties", {})
        return {k: sample(s, level) for k, s in fields.items() if k in schema.get("required", []) or level == 1}
    if kind == "array":
        return [sample(schema.get("items", {}), level) for _ in range(min(24, max(1, schema.get("minItems", 0))))]
    if kind in ["integer", "number"]:
        low = max(schema.get("minimum", -1e9), math.floor(schema.get("exclusiveMinimum", -1e9)) + 1)
        high = min(schema.get("maximum", 1e9), math.ceil(schema.get("exclusiveMaximum", 1e9)) - 1)
        return min(high, max(low, [0, 1, 50, 100, 5][level]))
    if kind == "boolean":
        return level % 2 == 1
    if kind == "string":
        return "2024-04-20" if schema.get("format") == "date" else "sample"
    return None


def freeze(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def run():
    parser = argparse.ArgumentParser()
    parser.add_argument("evidence", type=Path)
    parser.add_argument("native", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    descriptors = json.loads(args.evidence.read_text(encoding="utf-8"))["calculators"]
    requests, cases = [], []
    boolean_ids = []
    for d in descriptors:
        schema = d["inputSchema"]
        output_schema = d["resultSchema"]
        Draft202012Validator.check_schema(schema)
        Draft202012Validator.check_schema(output_schema)
        fields = schema.get("properties", {})
        required = schema.get("required", [])
        candidates = [None, {}, [], False] + [sample(schema, n) for n in range(5)]
        finite = schema.get("type") == "object" and bool(fields) and set(fields) == set(required) and len(fields) <= 12 and all(isinstance(s, dict) and s.get("type") == "boolean" for s in fields.values())
        if finite:
            boolean_ids.append(d["id"])
            candidates += [dict(zip(fields, values)) for values in itertools.product([False, True], repeat=len(fields))]
        for value in {freeze(v): v for v in candidates}.values():
            i = len(cases)
            cases.append((d, value))
            requests.append(freeze({"id": i, "op": "evaluate", "calculatorId": d["id"], "input": value}))
    raw = subprocess.run([str(args.native), "--serve"], input="\n".join(requests) + "\n",
                         stdout=subprocess.PIPE, text=True, encoding="utf-8", check=True)
    replies = [json.loads(line) for line in raw.stdout.splitlines()]
    assert len(replies) == len(cases)
    counts = collections.Counter()
    failed, incomplete, extra = [], [], []
    succeeded = set()
    for i, ((d, value), reply) in enumerate(zip(cases, replies)):
        assert reply["id"] == i
        res = reply["result"]
        assert res["calculatorId"] == d["id"] and res["clinicalVersion"] == d["clinicalVersion"] and res["engineVersion"] == d["engineVersion"]
        valid = Draft202012Validator(d["inputSchema"]).is_valid(value)
        ok = res["ok"]
        counts[f'input_schema_{valid}_native_ok_{ok}'] += 1
        if ok:
            succeeded.add(d["id"])
            validator = Draft202012Validator(d["resultSchema"])
            errors = list(validator.iter_errors(res["value"]))
            if errors:
                error = errors[0]
                failed.append({"calculator": d["id"], "input": value, "path": error.json_path,
                               "actual": error.instance if len(freeze(error.instance)) < 160 else "see native response",
                               "rule": error.validator, "constraint": error.validator_value})
        if valid and not ok:
            incomplete.append({"calculator": d["id"], "input": value, "code": res.get("code"), "reason": res.get("reason")})
        if not valid and ok:
            extra.append({"calculator": d["id"], "input": value})
    result = {"catalog": len(descriptors), "checked_schemas": 2*len(descriptors), "requests": len(cases), "successful_calculators": len(succeeded),
              "boolean_only_closed_input_assignments": boolean_ids, "counts": counts,
              "ok_responses_outside_result_schema": failed, "schema_valid_native_rejections": incomplete,
              "native_accepts_outside_input_schema": extra}
    args.output.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    print({k:v for k,v in result.items() if isinstance(v,int)}, counts)
    for label in ["ok_responses_outside_result_schema", "schema_valid_native_rejections", "native_accepts_outside_input_schema"]:
        print(label, len(result[label]), len({r["calculator"] for r in result[label]}))


if __name__ == "__main__":
    run()
