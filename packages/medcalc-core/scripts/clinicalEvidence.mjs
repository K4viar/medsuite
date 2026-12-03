import { createHash } from "node:crypto";
import { readFileSync, realpathSync } from "node:fs";
import path from "node:path";
import { preparePublicDocumentation } from "./preparePublicDocumentation";

const supportLabels = {
  "source-verified": "Passagem conferida na fonte",
  "repository-documented": "Documentado no repositório; conferência da fonte pendente",
  unverified: "Não verificado",
  "project-decision": "Decisão do aplicativo",
};

const kindLabels = {
  formula: "Fórmula",
  domain: "Domínio e população",
  classification: "Classificação",
  recommendation: "Recomendação",
  implementation: "Implementação",
};

function escape(value) {
  return String(value).replace(/[&<>"']/g, (character) => {
    return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[character];
  });
}

function isInternalRecord(source) {
  const artifactPath = source.artifact?.path;
  return (
    typeof artifactPath === "string" &&
    artifactPath.startsWith("docs/") &&
    artifactPath.endsWith(".md")
  );
}

function sourceLink(source) {
  if (!/^https?:\/\//i.test(source.url)) return escape(source.citation);
  return `<a href="${escape(source.url)}" rel="noopener noreferrer">${escape(source.citation)}</a>`;
}

function renderSourceItem(calculatorId, source, linkedSourceIds) {
  const artifact = source.artifact;
  const isLinked = linkedSourceIds.has(source.id);
  const parts = [
    `<p class="source-title">${sourceLink(source)}</p>`,
    `<p class="meta">Versão/edição: ${escape(source.version || "ainda não identificada")}</p>`,
    artifact
      ? `<p class="meta">Arquivo: <code>${escape(artifact.path)}</code><br>SHA-256: <code>${escape(artifact.sha256)}</code></p>`
      : '<p class="meta">Arquivo da fonte não fixado neste build.</p>',
  ];
  if (!isLinked && !isInternalRecord(source)) {
    parts.push(
      '<p class="meta">Bibliografia complementar registrada no descritor; sem vínculo direto a uma regra específica nesta revisão.</p>',
    );
  }
  return `<li id="${escape(calculatorId)}-source-${escape(source.id)}">${parts.join("")}</li>`;
}

function verifyArtifacts(rootDir, calculators) {
  const checked = new Map();
  const root = realpathSync(rootDir);
  for (const calculator of calculators) {
    for (const source of calculator.evidence.sources) {
      const artifact = source.artifact;
      if (!artifact) continue;
      const absolute = realpathSync(path.resolve(root, artifact.path));
      const relative = path.relative(root, absolute);
      if (relative === ".." || relative.startsWith(`..${path.sep}`) || path.isAbsolute(relative)) {
        throw new Error(`Fonte fora do repositório: ${calculator.id}/${source.id}`);
      }
      if (!/^[a-f0-9]{64}$/i.test(artifact.sha256)) {
        throw new Error(`SHA-256 inválido: ${calculator.id}/${source.id}`);
      }
      let digest = checked.get(absolute);
      if (!digest) {
        digest = createHash("sha256").update(readFileSync(absolute)).digest("hex");
        checked.set(absolute, digest);
      }
      if (digest !== artifact.sha256.toLowerCase()) {
        throw new Error(
          `Documento diferente do registrado: ${calculator.id}/${source.id} (${artifact.path})`,
        );
      }
    }
  }
  return checked.size;
}

function renderCalculator(calculator) {
  const { evidence } = calculator;
  const sources = new Map(evidence.sources.map((source) => [source.id, source]));
  const statements = new Map(
    calculator.formalStatements.map((theorem) => [theorem.name, theorem.statement]),
  );
  const linkedSourceIds = new Set(
    evidence.claims.flatMap((claim) => claim.sources.map((link) => link.sourceId)),
  );
  const claims = evidence.claims.map((claim) => {
    const links = claim.sources.map((link) => {
      const source = sources.get(link.sourceId);
      const citation = source?.citation ?? link.sourceId;
      const locator = escape(link.locator || "Localizador exato ainda não confirmado.");
      return `<li><a href="#${escape(calculator.id)}-source-${escape(link.sourceId)}">${escape(citation)}</a><p class="locator">${locator}</p></li>`;
    });
    const proofs = claim.theorems.map((name) => {
      const statement = statements.get(name) ?? "Declaração formal indisponível.";
      return `<details><summary><code>${escape(name)}</code></summary><pre>${escape(statement)}</pre></details>`;
    });
    const kindLabel = kindLabels[claim.kind] ?? claim.kind;
    const supportLabel = supportLabels[claim.support] ?? claim.support;
    return `<article id="${escape(calculator.id)}-claim-${escape(claim.id)}">
<h3>${escape(kindLabel)}: ${escape(claim.id)}</h3>
<p class="state">${escape(supportLabel)}</p>
<p>${escape(claim.statement)}</p>
${claim.notes ? `<p class="note">${escape(claim.notes)}</p>` : ""}
${links.length ? `<ul class="links">${links.join("")}</ul>` : "<p>Esta regra não tem vínculo com uma passagem de fonte confirmado.</p>"}
<p>Implementação: ${claim.declarations.map((name) => `<code>${escape(name)}</code>`).join(", ")}</p>
${proofs.length ? `<h4>Proposições verificadas por Lean</h4>${proofs.join("")}` : "<p>Nenhum teorema foi vinculado a esta regra.</p>"}
</article>`;
  });
  const clinicalSources = evidence.sources.filter((source) => !isInternalRecord(source));
  const internalSources = evidence.sources.filter((source) => isInternalRecord(source));
  const clinicalReferences = clinicalSources.map((source) =>
    renderSourceItem(calculator.id, source, linkedSourceIds),
  );
  const internalReferences = internalSources.map((source) =>
    renderSourceItem(calculator.id, source, linkedSourceIds),
  );
  return `<section class="calculator" id="${escape(calculator.id)}">
<h2>${escape(calculator.name)}</h2>
<p class="meta"><code>${escape(calculator.id)}</code> · versão clínica ${escape(calculator.clinicalVersion)}</p>
<p>${escape(calculator.description)}</p>
<details><summary>Regras, fontes e provas (${evidence.claims.length} vínculos)</summary>
${claims.join("")}
<h3>Fontes clínicas deste instrumento</h3><ol class="sources">${clinicalReferences.join("")}</ol>
${internalReferences.length ? `<h3>Registros internos do repositório</h3><ul class="sources">${internalReferences.join("")}</ul>` : ""}
<h3>Limites das provas declarados pelo instrumento</h3>
<ul>${calculator.verification.unverifiedScope.map((scope) => `<li>${escape(scope)}</li>`).join("")}</ul>
</details>
<p><a href="#catalog">Voltar ao catálogo</a></p>
</section>`;
}

export function prepareClinicalEvidence({ rootDir, reportPath }) {
  const report = JSON.parse(readFileSync(reportPath, "utf8"));
  const calculators = [...report.calculators].toSorted((left, right) =>
    left.id.localeCompare(right.id, "en"),
  );
  const artifactCount = verifyArtifacts(rootDir, calculators);
  const claimCount = calculators.reduce(
    (total, calculator) => total + calculator.evidence.claims.length,
    0,
  );
  const counts = Object.fromEntries(Object.keys(supportLabels).map((support) => [support, 0]));
  for (const calculator of calculators) {
    for (const claim of calculator.evidence.claims)
      counts[claim.support] = (counts[claim.support] ?? 0) + 1;
  }
  const html = `<!doctype html>
<html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="referrer" content="no-referrer"><link rel="icon" href="data:,"><title>Fundamentação científica · MedCalc</title>
<style>
:root{color-scheme:light dark;font:16px/1.6 system-ui,sans-serif;background:#fafbfc;color:#172b26}
body{max-width:72rem;margin:auto;padding:1.25rem}a{color:#17624a;overflow-wrap:anywhere}
h1,h2,h3,h4,h5{line-height:1.3}h2{margin-top:0}h4{font-size:1.05rem}h5{font-size:1rem}
nav ul{columns:18rem;list-style:none;padding:0}nav li{margin:.35rem 0}
.calculator{border:1px solid #b8c9c1;border-radius:.8rem;padding:1.25rem;margin:1.25rem 0;scroll-margin-top:1rem}
.calculator:target{border-color:#367c68;box-shadow:0 0 0 2px rgba(54,124,104,.22)}
article{border-left:3px solid #91afa1;padding:.25rem 1rem;margin:1.25rem 0;scroll-margin-top:1rem}
article:target{background:rgba(54,124,104,.07);border-radius:.4rem}
p{overflow-wrap:anywhere;white-space:pre-line;margin:.55rem 0}
li{overflow-wrap:anywhere;margin:.5rem 0;scroll-margin-top:1rem}
li:target{background:rgba(54,124,104,.1);border-radius:.35rem;padding:.35rem .5rem}
ul,ol{padding-left:1.35rem;margin:.55rem 0}
.sources>li{margin:.85rem 0}.source-title{margin:0}.locator{margin:.2rem 0 0;font-size:.93rem}.meta{margin:.25rem 0;font-size:.9rem;opacity:.85}
summary{cursor:pointer;padding:.6rem 0;font-weight:600}
code{font-size:.85em;overflow-wrap:anywhere}pre{white-space:pre-wrap;overflow-wrap:anywhere;padding:1rem;border:1px solid #b8c9c1;border-radius:.4rem;font-size:.85rem}
.state{font-weight:600}.note{border-left:2px solid #9d7d35;padding-left:.75rem}
a:focus-visible,summary:focus-visible{outline:3px solid #367c68;outline-offset:3px}
@media(prefers-color-scheme:dark){:root{background:#17221e;color:#ecf3ef}a{color:#a6d9c7}.calculator,pre{border-color:#547065}.calculator:target{border-color:#74bfa6;box-shadow:0 0 0 2px rgba(116,191,166,.28)}article:target{background:rgba(116,191,166,.09)}li:target{background:rgba(116,191,166,.14)}}
@media print{body{max-width:none;padding:0}nav{display:none}.calculator{break-before:page}details>*{display:block!important}}
</style></head><body><main>
<h1>Fundamentação científica</h1>
<p>Catálogo derivado dos módulos Lean do MedCalc. Motor ${escape(report.engineVersion)} · ${calculators.length} calculadoras · ${claimCount} vínculos de evidência · ${artifactCount} arquivos com identidade conferida.</p>
<p>A conferência de uma passagem, a identidade de um arquivo e uma prova matemática respondem a perguntas diferentes. Nenhum desses estados, isoladamente, certifica validade clínica. As proposições abaixo são extraídas do ambiente Lean compilado; os vínculos entre o texto científico e a regra continuam sujeitos a revisão.</p>
<ul>${Object.entries(supportLabels)
    .map(([support, label]) => `<li>${escape(label)}: ${counts[support]}</li>`)
    .join("")}</ul>
<nav id="catalog" aria-label="Instrumentos"><h2>Instrumentos</h2><ul>${calculators.map((calculator) => `<li><a href="#${escape(calculator.id)}">${escape(calculator.name)}</a></li>`).join("")}</ul></nav>
${calculators.map(renderCalculator).join("")}
</main><script>
(()=>{const openTarget=()=>{const raw=location.hash.slice(1);if(!raw)return;let id;try{id=decodeURIComponent(raw)}catch{return}const el=document.getElementById(id);if(!el)return;let details=el.closest('details');while(details){details.open=true;details=details.parentElement?details.parentElement.closest('details'):null}const own=el.matches('section.calculator')?el.querySelector(':scope > details'):null;if(own)own.open=true;el.scrollIntoView({block:'start'})};openTarget();window.addEventListener('hashchange',openTarget)})();
</script></body></html>`;
  const digest = createHash("sha256").update(html).digest("hex");
  const filename = `evidence-${digest.slice(0, 20)}.html`;
  const { documentationByCategory, files } = preparePublicDocumentation(calculators);
  return {
    html,
    files,
    config: {
      evidenceDocument: filename,
      evidenceCalculatorIds: calculators.map((calculator) => calculator.id),
      documentationByCategory,
    },
  };
}
