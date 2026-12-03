import csv
import json
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

repo, out = map(Path, sys.argv[1:])
paths = sorted(s.decode("utf-8") for s in subprocess.check_output(["git", "ls-files", "-z"], cwd=repo).split(b"\0") if s)
source_ext = {".ts",".tsx",".js",".mjs",".cjs",".kt",".kts",".java",".py",".lean",".swift",".sql",".sh",".ps1",".c",".cpp"}
signals = [
    ("test-name", re.compile(r"""^\s*(?:test|it|describe)(?:\.(?:each|skip|only|if|skipIf|concurrent))*\(\s*["'`]|^\s*def test_""")),
    ("theorem", re.compile(r"^\s*(?:private |public )?(?:theorem|lemma)\s")),
    ("schema-check", re.compile(r"Schema\.(?:makeFilter|isBetween|isPattern|isGreaterThan|isLessThan)|\.check\(")),
    ("state-guard", re.compile(r"^\s*(?:if\s*\(|if\s+.*:|case [\"']|guard\b|throw (?:new |new$)|raise [A-Z])")),
    ("sql-contract", re.compile(r"CREATE (?:TABLE|UNIQUE INDEX|TRIGGER)|FOREIGN KEY|PRIMARY KEY|CHECK\(")),
    ("documented-requirement", re.compile(r"\b(?:must|never|requires?|cannot|at most|always|exactly|only when)\b", re.I)),
]
areas = Counter()
sources = Counter()
sightings = Counter()
with (out/"tracked-files.tsv").open("w",encoding="utf-8",newline="") as f, (out/"source-predicates.tsv").open("w",encoding="utf-8",newline="") as q:
    files, predicates = csv.writer(f,delimiter="\t"), csv.writer(q,delimiter="\t")
    files.writerow(["path","area","classified_as","indexed_lines","predicate_lines"])
    predicates.writerow(["path","line","kind","source_excerpt"])
    for name in paths:
        parts = name.split("/")
        area = "/".join(parts[:2]) if len(parts)>2 and parts[0] in {"apps","packages","formal","quality"} else parts[0] if len(parts)>1 else "(root)"
        areas[area] += 1
        path = repo/name
        ext = path.suffix.lower()
        category = "source" if ext in source_ext else "document" if ext==".md" else "asset/configuration"
        rows = []
        lines = []
        if category in {"source","document"}:
            lines = path.read_text(encoding="utf-8-sig",errors="replace").splitlines()
            for i,line in enumerate(lines,1):
                for label,regex in signals:
                    if (category=="document") == (label=="documented-requirement") and regex.search(line):
                        rows.append([name,i,label,line.strip()[:260]])
                        sightings[label] += 1
                        break
            if category=="source":
                sources[area]+=1
        files.writerow([name,area,category,len(lines),len(rows)])
        predicates.writerows(rows)
cs = json.loads((out/"calculator-evidence.json").read_text(encoding="utf-8"))["calculators"]
with (out/"theorem-statements.tsv").open("w",encoding="utf-8",newline="") as f:
    writer=csv.writer(f,delimiter="\t")
    writer.writerow(["calculator","theorem","kernel_statement","claim_ids"])
    for c in cs:
        for t in c["formalStatements"]:
            claims=[k["id"] for k in c["evidence"]["claims"] if t["name"] in k["theorems"]]
            writer.writerow([c["id"],t["name"],t["statement"],", ".join(claims)])
summary={"commit":subprocess.check_output(["git","rev-parse","HEAD"],cwd=repo,text=True).strip(),"tracked_files":len(paths),
         "source_files":sum(sources.values()),"by_area":dict(sorted(areas.items())),"source_by_area":dict(sorted(sources.items())),
         "matched_source_lines":sightings, "published_theorem_links":sum(len(c["formalStatements"]) for c in cs),
         "distinct_published_theorems":len({t["name"] for c in cs for t in c["formalStatements"]}),
         "evidence_claim_support":Counter(cl["support"] for c in cs for cl in c["evidence"]["claims"])}
(out/"coverage.json").write_text(json.dumps(summary,indent=2,ensure_ascii=False),encoding="utf-8")
print({k:v for k,v in summary.items() if k not in {"by_area","source_by_area"}})
