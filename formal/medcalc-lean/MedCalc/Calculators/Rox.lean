module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Rox

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "rox-index"
def clinicalVersion := "1.0.1"
def spo2Range : NumberRange := .fromNats 50 100
def fio2Range : NumberRange := .fromNats 21 100
def respiratoryRateRange : NumberRange := .fromNats 1 100

inductive Hour where
  | two | six | twelve
  deriving DecidableEq

def Hour.code : Hour → String
  | .two => "2"
  | .six => "6"
  | .twelve => "12"

def Hour.failureThreshold : Hour → ExactRat
  | .two => (ExactRat.ofNat 285).divPosNat 100 (by decide)
  | .six => (ExactRat.ofNat 347).divPosNat 100 (by decide)
  | .twelve => (ExactRat.ofNat 385).divPosNat 100 (by decide)

def favorableThreshold : ExactRat := (ExactRat.ofNat 488).divPosNat 100 (by decide)

def hours : Array Hour := #[.two, .six, .twelve]
def applicableContext := "adult-pneumonia-hfnc"

structure Input where
  applicable : Bool
  spo2 : JsonNum
  fio2Percent : JsonNum
  respiratoryRate : JsonNum
  hour : Hour

def parseInput (value : Value) : Option Input := do
  let context ← value.getStr? "context"
  if context != applicableContext && context != "other" then none else
    let time ← value.getStr? "timeHours"
    let hour ← hours.find? (fun hour => hour.code == time)
    let spo2 ← spo2Range.read value "spo2Percent"
    let fio2Percent ← fio2Range.read value "fio2Percent"
    let respiratoryRate ← respiratoryRateRange.read value "respiratoryRate"
    return { applicable := context == applicableContext, spo2, fio2Percent, respiratoryRate, hour }

inductive Band where
  | higherRisk | indeterminate | lowerRisk
  deriving DecidableEq

def Band.code : Band → String
  | .higherRisk => "higher-risk"
  | .indeterminate => "indeterminate"
  | .lowerRisk => "lower-risk"

def Band.summary : Band → String
  | .higherRisk => "Faixa associada a maior risco de falha da CNAF no estudo original."
  | .indeterminate => "Zona indeterminada no estudo original; o índice isolado não define a evolução."
  | .lowerRisk => "Faixa associada a menor risco de intubação no estudo original; não garante sucesso da CNAF."

def Band.severity : Band → Severity
  | .higherRisk => .high
  | .indeterminate => .moderate
  | .lowerRisk => .low

def classify (raw : ExactRat) (hour : Hour) : Band :=
  if raw.ge favorableThreshold then .lowerRisk
  else if raw.lt hour.failureThreshold then .higherRisk
  else .indeterminate

def sfRatio (input : Input) : Option ExactRat :=
  ((ExactRat.ofJsonNum input.spo2).mul (.ofNat 100)).div? (.ofJsonNum input.fio2Percent)

def rawRox (sf : ExactRat) (input : Input) : Option ExactRat :=
  sf.div? (.ofJsonNum input.respiratoryRate)

def calculate (input : Input) (sf rox : ExactRat) : SimpleClinicalResult :=
  let band := classify rox input.hour
  { title := "Índice ROX"
    value := .num (rox.roundToJsonNum 2)
    tone := if band = .higherRisk then .warning else .info
    extraFields := #[
      ("rox", .num (rox.roundToJsonNum 18)),
      ("sfRatio", .num (sf.roundToJsonNum 18)), ("band", .str band.code)]
    metrics := some #[
      { label := "Avaliação após início da CNAF", value := .str input.hour.code, unit := some "h" },
      { label := "SpO₂/FiO₂", value := .num (sf.roundToJsonNum 1) }]
    breakdown := some #[
      { label := "SpO₂", value := .num input.spo2, unit := some "%" },
      { label := "FiO₂", value := .num input.fio2Percent, unit := some "%" },
      { label := "Frequência respiratória", value := .num input.respiratoryRate, unit := some "irpm" }]
    interpretation :=
      { severity := band.severity
        summary := band.summary
        recommendationLevel := .consider
        recommendations := #[
          "Interprete junto à evolução clínica e às medidas seriadas, com avaliação pela equipe responsável."]
        warnings := #[
          { level := .danger
            message := "Não espere uma nova pontuação nem use um valor favorável para retardar avaliação e suporte ventilatório quando houver deterioração." },
          { level := .caution
            message := "Aplicação limitada a adultos com pneumonia e insuficiência respiratória hipoxêmica em cânula nasal de alto fluxo. Não extrapole automaticamente para pediatria, outras causas ou modalidades de oxigênio." },
          { level := .caution
            message := "Confirme qualidade da oximetria, FiO₂ configurada e frequência respiratória no mesmo momento. A classificação usa o valor sem arredondamento; não estima uma probabilidade individual nem prescreve intubação." }
        ] } }

theorem rox_recovers_oxygenation (input : Input) (sf rox : ExactRat)
    (oxygenPositive : 0 < (ExactRat.ofJsonNum input.fio2Percent).num)
    (breathing : 0 < (ExactRat.ofJsonNum input.respiratoryRate).num)
    (sfComputed : sfRatio input = some sf) (roxComputed : rawRox sf input = some rox) :
    (sf.mul (.ofJsonNum input.fio2Percent)).eqVal ((ExactRat.ofJsonNum input.spo2).mul (.ofNat 100)) ∧
    (rox.mul (.ofJsonNum input.respiratoryRate)).eqVal sf :=
  ⟨ExactRat.div?_mul_of_pos _ _ _ oxygenPositive sfComputed,
   ExactRat.div?_mul_of_pos _ _ _ breathing roxComputed⟩

theorem time_specific_thresholds :
    Hour.two.failureThreshold.eqVal (.ofJsonNum (JsonNum.ofScaled 285 2)) ∧
    Hour.six.failureThreshold.eqVal (.ofJsonNum (JsonNum.ofScaled 347 2)) ∧
    Hour.twelve.failureThreshold.eqVal (.ofJsonNum (JsonNum.ofScaled 385 2)) := by
  exact ⟨rfl, rfl, rfl⟩

theorem source_cutoffs (raw : ExactRat) (hour : Hour) :
    (classify raw hour = .lowerRisk ↔ raw.ge favorableThreshold = true) ∧
    (classify raw hour = .higherRisk ↔ raw.ge favorableThreshold = false ∧ raw.lt hour.failureThreshold = true) ∧
    (classify raw hour = .indeterminate ↔ raw.ge favorableThreshold = false ∧ raw.lt hour.failureThreshold = false) := by
  by_cases lower : raw.ge favorableThreshold = true <;> by_cases higher : raw.lt hour.failureThreshold = true <;>
    simp [classify, lower, higher]

theorem severity_uses_raw_rox (input : Input) (sf rox : ExactRat) :
    (calculate input sf rox).interpretation.severity = (classify rox input.hour).severity := by
  rfl

theorem exact_failure_cutoffs_are_indeterminate :
    classify Hour.two.failureThreshold .two = .indeterminate ∧
    classify Hour.six.failureThreshold .six = .indeterminate ∧
    classify Hour.twelve.failureThreshold .twelve = .indeterminate ∧
    classify favorableThreshold .two = .lowerRisk ∧
    classify favorableThreshold .six = .lowerRisk ∧
    classify favorableThreshold .twelve = .lowerRisk := by
  decide

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "failure_thresholds_at_2_6_12_hours", "strict_failure_and_inclusive_favorable_cutoff",
      "exact_failure_cutoffs_fall_in_indeterminate_zone",
      "classification_before_display_rounding", "no_result_outside_applicable_context"
    ]
    unverifiedScope := #[
      "The source thresholds associate ROX with intubation risk in adults with pneumonia on HFNC. The instrument cannot determine intubation, justify delayed care or predict an individual probability.",
      "The risk classification uses the exact input ratio. Measurement uncertainty and the operational input limits are outside the formal proof."
    ] }

def evaluateInput (input : Input) : Value :=
  if !input.applicable then errorEnvelope calculatorId clinicalVersion "NOT_APPLICABLE"
    "Esta versão do ROX se limita ao contexto adulto de pneumonia em CNAF. Não há classificação para outros contextos."
  else match sfRatio input with
    | some sf =>
      match rawRox sf input with
      | some rox => okEnvelope calculatorId clinicalVersion verification (calculate input sf rox).toJson
      | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe uma frequência respiratória maior que zero."
    | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" "Informe uma FiO₂ maior que zero."

theorem no_result_outside_applicable_context (input : Input) (outside : input.applicable = false) :
    (evaluateInput input).getBool? "ok" = some false := by
  simp [evaluateInput, outside] <;> decide

def evaluateJson (input : Value) : Value :=
  match parseInput input with
  | some data => evaluateInput data
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe todos os campos, com SpO₂ e FiO₂ em porcentagem e frequência respiratória válida."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Roca O, et al. Am J Respir Crit Care Med. 2019;199:1368–1376. https://pubmed.ncbi.nlm.nih.gov/30576221/"
        url := "https://pubmed.ncbi.nlm.nih.gov/30576221/"
        version := "2019; AJRCCM 199(11):1368–1376; PMID 30576221; DOI 10.1164/rccm.201803-0589OC" },
      { id := "ref-2"
        citation := "Roca O, Caralt B, Ricard JD. Am J Respir Crit Care Med. 2019;200:117–119. DOI: 10.1164/rccm.201903-0571LE."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC6603055/"
        version := "2019; AJRCCM 200(1):117–119; PMC6603055; PMID 30896963" }
    ]
    claims := #[
      { id := "rox-formula"
        kind := .formula
        statement := "ROX é (SpO₂/FiO₂) dividido pela frequência respiratória, com FiO₂ como fração e SpO₂ expressa em porcentagem."
        sources := #[
          { sourceId := "ref-1", locator := "Resumo PubMed (PMID 30576221), Objectives: definição do índice ROX" },
          { sourceId := "ref-2", locator := "Correspondência integral (PMC6603055): exemplos numéricos com FiO₂ em fração (0,5 e 0,8) e frequência respiratória" }
        ]
        declarations := #["MedCalc.Calculators.Rox.sfRatio", "MedCalc.Calculators.Rox.rawRox"]
        theorems := #["MedCalc.Calculators.Rox.rox_recovers_oxygenation"]
        support := .sourceVerified
        notes := "Definição conferida em 2026-11-21 no resumo PubMed 30576221 e na resposta aberta dos autores (PMC6603055). O texto integral de AJRCCM 199:1368–1376 retornou HTTP 403; a interface converte FiO₂ de porcentagem para fração." },
      { id := "time-specific-cutoffs"
        kind := .classification
        statement := "Em 2, 6 e 12 horas, ROX ≥4,88 foi associado a menor risco; valores <2,85, <3,47 e <3,85, respectivamente, a falha de CNAF; a faixa intermediária requer reavaliação seriada."
        sources := #[
          { sourceId := "ref-1", locator := "Resumo PubMed (PMID 30576221), Measurements and Main Results: cortes ≥4,88 e <2,85 / <3,47 / <3,85 em 2, 6 e 12 h" },
          { sourceId := "ref-2", locator := "Correspondência integral (PMC6603055): confirmação dos cortes 2,85, 3,47, 3,85 e 4,88 e recomendação de reavaliar a zona indeterminada em 1–2 h" }
        ]
        declarations := #["MedCalc.Calculators.Rox.Hour.failureThreshold", "MedCalc.Calculators.Rox.favorableThreshold", "MedCalc.Calculators.Rox.classify"]
        theorems := #["MedCalc.Calculators.Rox.time_specific_thresholds", "MedCalc.Calculators.Rox.source_cutoffs", "MedCalc.Calculators.Rox.exact_failure_cutoffs_are_indeterminate"]
        support := .sourceVerified
        notes := "Valores, operadores e manejo da zona indeterminada conferidos em 2026-11-21 no resumo primário (PMID 30576221) e no texto integral da resposta dos autores (PMC6603055); associações de coorte não garantem sucesso nem determinam intubação individual." },
      { id := "hfnc-pneumonia-domain"
        kind := .domain
        statement := "O estudo avaliou pneumonia com insuficiência respiratória aguda em CNAF; o resultado precisa de avaliação seriada e não deve retardar intubação indicada clinicamente."
        sources := #[
          { sourceId := "ref-1", locator := "Resumo PubMed (PMID 30576221), Rationale, Methods e Conclusions" },
          { sourceId := "ref-2", locator := "Correspondência integral (PMC6603055): monitoramento seriado do ROX ao longo do tempo na UTI" }
        ]
        declarations := #["MedCalc.Calculators.Rox.applicableContext", "MedCalc.Calculators.Rox.evaluateInput", "MedCalc.Calculators.Rox.calculate"]
        theorems := #["MedCalc.Calculators.Rox.no_result_outside_applicable_context"]
        support := .sourceVerified
        notes := "Contexto de pneumonia em CNAF e preocupação com não retardar intubação conferidos em 2026-11-21 no resumo (PMID 30576221) e na resposta dos autores (PMC6603055). O texto integral do artigo de validação (AJRCCM 199:1368–1376) retornou 403; a restrição adulta explícita e os limites numéricos de entrada são recortes conservadores da aplicação." },
      { id := "raw-classification"
        kind := .implementation
        statement := "A classificação utiliza ROX não arredondado; intervalos numéricos de entrada são guardas operacionais."
        sources := #[]
        declarations := #["MedCalc.Calculators.Rox.spo2Range", "MedCalc.Calculators.Rox.fio2Range", "MedCalc.Calculators.Rox.respiratoryRateRange", "MedCalc.Calculators.Rox.calculate"]
        theorems := #["MedCalc.Calculators.Rox.severity_uses_raw_rox"]
        support := .projectDecision
        notes := "Decisão explícita de implementação: classifica com o valor bruto antes do arredondamento da apresentação e aplica guardas operacionais de intervalo de entrada; não valida todos os limites de entrada." }
    ]
    publicDocs := #[
      { method := "ROX combina SpO₂, FiO₂ e frequência respiratória."
        population := "Adultos com insuficiência respiratória hipoxêmica por pneumonia tratados com cânula nasal de alto fluxo (CNAF)."
        variant := "ROX original com cortes temporais de Roca 2019. Sem ROX-HR e sem estimativa de PaO₂/FiO₂."
        calculation := "ROX = [SpO₂ (%) / (FiO₂ (%) / 100)] / frequência respiratória. A classificação usa a razão exata. A tela mostra o valor com até duas casas."
        thresholds := "Maior risco: ROX <2,85 às 2 h, <3,47 às 6 h ou <3,85 às 12 h. Menor risco associado: ROX ≥4,88 nesses tempos. Intervalo restante, inclusive igualdade ao corte inferior: indeterminado."
        interpretation := "Associação observacional com falha da CNAF/intubação; não é uma probabilidade individual ou decisão terapêutica."
        limitations := "Não retardar atendimento ou escalonamento por um resultado. Oximetria, FiO₂ e evolução clínica precisam ser avaliadas. Não extrapolar automaticamente os cortes para crianças, COVID-19, outras etiologias ou outros dispositivos. Os limites de entrada são guardas operacionais, não novos limiares prognósticos."
        inputs := #[
          { label := "Contexto", unit := "categoria", notes := some "Exige confirmação explícita da população; outros contextos não geram resultado." },
          { label := "SpO₂", unit := "%", notes := some "Interface limitada a 50–100%." },
          { label := "FiO₂", unit := "%", notes := some "21–100%; não informar fração." },
          { label := "Frequência respiratória", unit := "irpm", notes := some "1–100; no mesmo momento da oximetria." },
          { label := "Tempo após início da CNAF", unit := "horas", notes := some "Somente medições em 2, 6 ou 12 horas; sem interpolação." }
        ]
        sources := #[
          { id := "roca2019-rox"
            reference := .evidence "ref-1" (some "Roca O, et al. Am J Respir Crit Care Med. 2019;199(11):1368–1376. DOI: 10.1164/rccm.201803-0589OC.") none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo PubMed (PMID 30576221) conferido: fórmula, coorte de 191 pacientes com pneumonia/CNAF, tempos 2/6/12 h e cortes ≥4,88 e <2,85/<3,47/<3,85. Texto integral retornou HTTP 403." },
          { id := "roca2019-reply"
            reference := .evidence "ref-2" (some "Roca O, Caralt B, Ricard JD. Reply to Tatkov, to Karim and Esquinas, and to Tulaimat. Am J Respir Crit Care Med. 2019;200(1):117–119. PMC6603055.") none
            role := "context"
            supports := #["calculation", "thresholds", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral (PMC6603055) conferido: confirma FiO₂ em fração, cortes 2,85 / 3,47 / 3,85 / 4,88 e reavaliação seriada em 1–2 h na zona indeterminada." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Fórmula, cortes e monitoramento seriado conferidos no resumo primário e na resposta integral dos autores (PMC6603055); artigo original de validação retornou HTTP 403 e guardas numéricos são escolhas operacionais." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Índice ROX"
    category := "respiratory-oxygenation"
    description := "Oxigenação e frequência respiratória em adultos com pneumonia em CNAF"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Roca O, et al. Am J Respir Crit Care Med. 2019;199:1368–1376. https://pubmed.ncbi.nlm.nih.gov/30576221/",
      "Roca O, Caralt B, Ricard JD. Am J Respir Crit Care Med. 2019;200:117–119. DOI: 10.1164/rccm.201903-0571LE."
    ]
    inputSchemaJson := Schema.object #[
      ("context", Schema.stringEnum #[applicableContext, "other"]),
      ("spo2Percent", spo2Range.schema), ("fio2Percent", fio2Range.schema),
      ("respiratoryRate", respiratoryRateRange.schema), ("timeHours", Schema.stringEnum (hours.map Hour.code))
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("rox", Schema.number), ("sfRatio", Schema.number),
      ("band", Schema.stringEnum (#[Band.higherRisk, .indeterminate, .lowerRisk].map Band.code))
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Rox
