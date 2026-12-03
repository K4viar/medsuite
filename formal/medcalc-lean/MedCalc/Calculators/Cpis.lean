module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Cpis

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "cpis-pneumonia-hospitalar"
def clinicalVersion := "1.3.0"

def temperatures : Vector String 3 := #v["normal", "mild-fever", "extreme"]
def leukocytes : Vector String 3 := #v["normal", "abnormal", "abnormal-with-bands"]
private def secretions : Vector String 3 := #v["rare", "abundant-nonpurulent", "abundant-purulent"]
private def radiographs : Vector String 3 := #v["no-infiltrate", "diffuse-patchy", "localized"]
private def cultures : Vector String 3 := #v["none-or-mild", "moderate-or-florid", "gram-consistent"]
private def oxygenationKeys : Vector String 2 := #v["pf-over-240-or-ards", "pf-240-or-less-no-ards"]

structure Input where
  isAdult : Bool
  isMechanicallyVentilated : Bool
  hasSuspectedVapAfter48Hours : Bool
  temperature : Fin 3
  leukocytes : Fin 3
  trachealSecretions : Fin 3
  radiograph : Fin 3
  culture : Fin 3
  oxygenation : Fin 2

private def readCategory {n : Nat} (choices : Vector String n) (json : Value) (key : String) : Option (Fin n) := do
  let value ← json.getStr? key
  (List.finRange n).find? (fun i => choices[i] == value)

def parseInput (json : Value) : Option Input := do
  let adult ← json.getBool? "isAdult"
  let ventilated ← json.getBool? "isMechanicallyVentilated"
  let afterWindow ← json.getBool? "hasSuspectedVapAfter48Hours"
  let temperature ← readCategory temperatures json "temperature"
  let blood ← readCategory leukocytes json "leukocytes"
  let secretions ← readCategory secretions json "trachealSecretions"
  let radiograph ← readCategory radiographs json "radiograph"
  let culture ← readCategory cultures json "culture"
  let oxygenation ← readCategory oxygenationKeys json "oxygenation"
  return ⟨adult, ventilated, afterWindow, temperature, blood, secretions, radiograph, culture, oxygenation⟩

def scopeError (input : Input) : Option String :=
  if !input.isAdult then some "Esta implementação do CPIS é restrita a pacientes adultos."
  else if !input.isMechanicallyVentilated then some "CPIS para PAV não se aplica sem ventilação mecânica invasiva."
  else if !input.hasSuspectedVapAfter48Hours then
    some "CPIS para PAV não se aplica fora da suspeita após mais de 48 horas de ventilação."
  else none

theorem scope_requires_all_confirmations (input : Input) :
    scopeError input = none ↔ input.isAdult = true ∧ input.isMechanicallyVentilated = true ∧
      input.hasSuspectedVapAfter48Hours = true := by
  cases input with
  | mk adult ventilated afterWindow _ _ _ _ _ _ =>
    cases adult <;> cases ventilated <;> cases afterWindow <;> simp [scopeError]

def oxygenationPoints (category : Fin 2) : Nat := 2 * category.val

def score (input : Input) : Nat :=
  input.temperature.val + input.leukocytes.val + input.trachealSecretions.val +
  input.radiograph.val + input.culture.val + oxygenationPoints input.oxygenation

theorem score_le_twelve (input : Input) : score input ≤ 12 := by
  have t := input.temperature.isLt
  have l := input.leukocytes.isLt
  have s := input.trachealSecretions.isLt
  have r := input.radiograph.isLt
  have c := input.culture.isLt
  have o := input.oxygenation.isLt
  unfold score oxygenationPoints
  omega

theorem oxygenation_points_zero_or_two (category : Fin 2) :
    oxygenationPoints category = 0 ∨ oxygenationPoints category = 2 := by
  have h := category.isLt
  unfold oxygenationPoints
  omega

theorem source_temperature_and_leukocyte_weights :
    temperatures[(0 : Fin 3)] = "normal" ∧ temperatures[(1 : Fin 3)] = "mild-fever" ∧
    temperatures[(2 : Fin 3)] = "extreme" ∧ leukocytes[(0 : Fin 3)] = "normal" ∧
    leukocytes[(1 : Fin 3)] = "abnormal" ∧ leukocytes[(2 : Fin 3)] = "abnormal-with-bands" := by decide

def aboveCutoff (points : Nat) : Bool := decide (6 < points)

theorem above_classic_cutoff_iff (points : Nat) : aboveCutoff points = true ↔ 7 ≤ points := by
  simp [aboveCutoff]
  omega

private def row {n : Nat} (label : String) (choices : Vector String n) (choice : Fin n)
    (points : Nat := choice.val) : BreakdownItem :=
  { label, value := .str choices[choice], points := some (JsonNum.ofNat points) }

def calculate (input : Input) : SimpleClinicalResult :=
  let points := score input
  let above := aboveCutoff points
  let label := if above then "acima do ponto de corte clássico para suspeita de pneumonia associada à ventilação"
    else "abaixo do ponto de corte clássico; resultado indeterminado"
  { title := "CPIS"
    value := .num (JsonNum.ofNat points)
    unit := some "pontos"
    tone := if above then .warning else .info
    metrics := some #[{ label := "Ponto de corte clássico", value := .str ">6" }]
    breakdown := some #[
      row "Temperatura" temperatures input.temperature,
      row "Leucócitos" leukocytes input.leukocytes,
      row "Secreções traqueais" secretions input.trachealSecretions,
      row "Radiografia" radiographs input.radiograph,
      row "Cultura" cultures input.culture,
      row "Oxigenação" oxygenationKeys input.oxygenation (oxygenationPoints input.oxygenation)
    ]
    interpretation := {
      severity := if above then .moderate else .none
      summary := s!"CPIS {points}/12: {label}."
      recommendationLevel := .consider
      recommendations := #[
        "Se o serviço ainda registrar CPIS, interprete-o apenas como dado complementar e conduza a suspeita de PAV por critérios clínicos, imagem, microbiologia e protocolo institucional."
      ]
      warnings := #[
        { level := .caution
          message := "A ATS/IDSA prefere critérios clínicos ao CPIS para decidir o início de antibiótico e recomenda não usar CPIS para orientar sua suspensão." },
        { level := .info
          message := "CPIS não confirma nem exclui PAV e não substitui os critérios nacionais de vigilância e notificação da Anvisa." }
      ] }
    extraFields := #[
      ("score", Value.ofNat points),
      ("likelihood", .str (if above then "above-classic-cutoff" else "indeterminate"))
    ] }

theorem cutoff_never_changes_antibiotic_guidance (input : Input) :
    (calculate input).interpretation.recommendationLevel = .consider := by
  simp [calculate]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "all_three_scope_confirmations_are_required",
      "temperature_and_leukocyte_category_order_matches_source_weights",
      "two_or_zero_oxygenation_points_and_twelve_point_total_bound",
      "classic_cutoff_is_strictly_above_six",
      "cutoff_does_not_escalate_the_recommendation_level"
    ]
    unverifiedScope := #[
      "The caller selects the ordinal categories. The selections describe the original 24-hour secretion sum and semiquantitative culture/Gram grades. Displayed source temperature bins leave 36.1–36.4 °C unspecified.",
      "The input affirms elapsed time over 48 hours. Anvisa surveillance counts calendar days from ventilation day one, so day three and elapsed hours are not universally interchangeable.",
      "ATS/IDSA uses clinical criteria rather than the CPIS to decide antibiotic initiation and advises against CPIS-guided discontinuation. The score does not establish presence or absence of VAP."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Selecione a aplicabilidade e todos os domínios do CPIS."
  | some input =>
    match scopeError input with
    | some reason => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" reason
    | none => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "reference-1"
        citation := "Pugin J, et al. Am Rev Respir Dis. 1991;143(5 Pt 1):1121-1129, Table 1. https://www.aamr.org.ar/secciones/infecciones_pulmonares/indicecpis.pdf"
        url := "https://www.aamr.org.ar/secciones/infecciones_pulmonares/indicecpis.pdf"
        version := "1991" },
      { id := "reference-2"
        citation := "Kalil AC, et al. Clin Infect Dis. 2016;63(5):e61-e111. https://www.idsociety.org/practice-guideline/hap_vap/"
        url := "https://www.idsociety.org/practice-guideline/hap_vap/"
        version := "ATS/IDSA HAP/VAP 2016, página oficial com correções de 2017" },
      { id := "reference-3"
        citation := "Anvisa. Nota Técnica GVIMS/GGTES/DIRE3 nº 03/2026, critérios diagnósticos de IRAS. https://www.saude.sc.gov.br/index.php/pt/servicos/coordenacao-estadual-de-monitoramento-e-prevencao-de-infeccao-em-servicos-de-saude-cempi/notas-tecnicas-cempi/nota-tecnica-n-03-2026-criterios-de-iras/download"
        url := "https://www.saude.sc.gov.br/index.php/pt/servicos/coordenacao-estadual-de-monitoramento-e-prevencao-de-infeccao-em-servicos-de-saude-cempi/notas-tecnicas-cempi/nota-tecnica-n-03-2026-criterios-de-iras/download"
        version := "2026" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: docs/clinical-references/medcalc/references/cpis-pneumonia-hospitalar.md. Interpretação documentada; não é a publicação científica original."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/cpis-pneumonia-hospitalar.md", sha256 := "8ee94217d3cc7cb4030f2a9582466931f2e4182bef2cbf7e0ca9950d3bbb2033" } }
    ]
    claims := #[
      { id := "formula-1"
        kind := .formula
        statement := "CPIS usa seis domínios: temperatura, leucócitos/bastonemia, secreção, radiografia, cultura e oxigenação; soma 0–12, com corte histórico >6. PaO₂/FiO₂ pontua 0 ou 2."
        sources := #[{ sourceId := "reference-1", locator := "Pugin, p. 1122, Clinical Variables e Tabela 1, e p. 1123, Results" }]
        declarations := #["MedCalc.Calculators.Cpis.temperatures", "MedCalc.Calculators.Cpis.leukocytes", "MedCalc.Calculators.Cpis.oxygenationPoints", "MedCalc.Calculators.Cpis.score", "MedCalc.Calculators.Cpis.aboveCutoff"]
        theorems := #["MedCalc.Calculators.Cpis.score_le_twelve", "MedCalc.Calculators.Cpis.oxygenation_points_zero_or_two", "MedCalc.Calculators.Cpis.source_temperature_and_leukocyte_weights", "MedCalc.Calculators.Cpis.above_classic_cutoff_iff"]
        support := .sourceVerified
        notes := "Conferência direta da tabela impressa em 21/11/2026. A soma varia de 0 a 12 e o estudo aplicou >6. O volume de secreções soma as cruzes de 24 h e a cultura e o Gram usam graus semiquantitativos. A tabela deixa 36,1–36,4 °C sem pontuação." },
      { id := "recommendation-1"
        kind := .recommendation
        statement := "ATS/IDSA recomenda critérios clínicos para iniciar antibiótico, sem usar CPIS como guia; também recomenda não usar CPIS para decidir interrupção."
        sources := #[{ sourceId := "reference-2", locator := "Seções VII e XXV, Recommendation" }]
        declarations := #["MedCalc.Calculators.Cpis.calculate"]
        theorems := #["MedCalc.Calculators.Cpis.cutoff_never_changes_antibiotic_guidance"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: Texto oficial ATS/IDSA 2016 conferido nas duas recomendações. Não declara CPIS teste confirmatório ou excludente de PAV." },
      { id := "domain-1"
        kind := .domain
        statement := "O app exige adulto, ventilação invasiva e suspeita de PAV após mais de 48 horas; a definição de vigilância Anvisa é distinta e não é substituída por CPIS."
        sources := #[{ sourceId := "reference-1", locator := "Patients, p. 1122 (ventilação por mais de 72 horas na coorte original)" }, { sourceId := "reference-3", locator := "Nota Técnica 03/2026, seção 3.2, Quadro 25" }, { sourceId := "documentation-1", locator := "Implemented applicability gates" }]
        declarations := #["MedCalc.Calculators.Cpis.scopeError", "MedCalc.Calculators.Cpis.parseInput"]
        theorems := #["MedCalc.Calculators.Cpis.scope_requires_all_confirmations"]
        support := .projectDecision
        notes := "A Anvisa usa dias de calendário e inclui outras idades. As três confirmações são critérios de entrada do aplicativo e não reproduzem a coorte histórica nem a definição de vigilância." }
    ]
    publicDocs := #[
      { toolId := some "cpis-pneumonia-hospitalar"
        method := "CPIS clássico de seis domínios, mantido como adjunto legado para suspeita de pneumonia associada à ventilação (PAV), sem reivindicar confirmação ou exclusão diagnóstica."
        population := "Esta implementação é restrita a adulto, em ventilação mecânica invasiva, com suspeita de PAV após mais de 48 horas de ventilação. A Anvisa conta dias de calendário para vigilância epidemiológica."
        variant := "Seis domínios clássicos, máximo 12, cutoff >6. Gates modernos de escopo (adulto, VM invasiva, >48 h) são critérios de aplicabilidade e não itens de pontuação. Não implementa progressão radiográfica adicional de variantes seriadas."
        calculation := "Cada domínio soma 0–2 pontos, máximo 12. Temperatura: 36,5–38,4=0; 38,5–38,9=1; ≤36 ou ≥39=2. Leucócitos 4.000–11.000=0; fora disso=1; fora disso com bandas ≥500/mm³=2. Secreções <14 cruzes em 24 h=0, ≥14=1, ≥14 com purulência=2. Rx nenhum/difuso-localizado=0/1/2. Cultura ≤1+=0, >1+=1, >1+ com o mesmo patógeno >1+ no Gram=2. P/F >240 ou SARA=0; ≤240 sem SARA=2."
        thresholds := "CPIS >6 é rotulado como acima do ponto de corte clássico; 0–6 permanece indeterminado e nunca é apresentado como exclusão de PAV. O código não acrescenta item separado de progressão radiográfica de variantes de reavaliação em 72 horas."
        interpretation := "Se o serviço ainda registra CPIS, o número deve ser apenas complementar. ATS/IDSA prefere critérios clínicos ao CPIS para decidir início de antibiótico e sugere não usá-lo para suspensão. A definição nacional ANVISA de PAV usa critérios próprios de vigilância/notificação e não é substituída pelo escore."
        limitations := "O estudo de desenvolvimento foi pequeno e CPIS tem acurácia diagnóstica limitada; Fartoukh encontrou desempenho baixo do escore isolado. A tabela clássica deixa lacunas categóricas como 36,1–36,4 °C, que a interface preserva em vez de inventar pontuação. A ANVISA inclui faixas etárias além de adultos em sua definição nacional, mas esta implementação não extrapola CPIS para pediatria."
        inputs := #[
          { label := "Adulto", unit := "Sim/Não explícito" },
          { label := "Ventilação mecânica invasiva", unit := "Sim/Não explícito" },
          { label := "Suspeita de PAV após mais de 48 horas", unit := "Sim/Não explícito" },
          { label := "Temperatura", unit := "categoria: 36,5–38,4; 38,5–38,9; ≤36 ou ≥39 °C" },
          { label := "Leucócitos", unit := "categoria por células/mm³ e bandas" },
          { label := "Secreções traqueais", unit := "soma de cruzes em 24 h e presença de purulência" },
          { label := "Radiografia", unit := "sem infiltrado; difuso/manchas; localizado" },
          { label := "Cultura de aspirado traqueal", unit := "graduação semiquantitativa da cultura e do mesmo patógeno no Gram" },
          { label := "Oxigenação", unit := "categoria P/F >240 ou SARA; P/F ≤240 sem SARA" }
        ]
        sources := #[
          { id := "pugin1991"
            reference := .publicContext "Pugin J, Auckenthaler R, Mili N, Janssens JP, Lew PD, Suter PM. Diagnosis of ventilator-associated pneumonia by bacteriologic analysis of bronchoscopic and nonbronchoscopic blind bronchoalveolar lavage fluid. Am Rev Respir Dis. 1991;143:1121–1129. DOI: 10.1164/ajrccm/143.5_Pt_1.1121." (some "https://pubmed.ncbi.nlm.nih.gov/2024824/")
            role := "definition"
            supports := #["method", "population", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Tabela 1 e Métodos, p. 1122, e Resultados, p. 1123. Conferidos os seis domínios, a soma das cruzes de secreção em 24 h, o Gram semiquantitativo e o corte >6." },
          { id := "fartoukh2003"
            reference := .publicContext "Fartoukh M, Maitre B, Honoré S, Cerf C, Zahar JR, Brun-Buisson C. Diagnosing pneumonia during mechanical ventilation: the Clinical Pulmonary Infection Score revisited. Am J Respir Crit Care Med. 2003;168:173–179. DOI: 10.1164/rccm.200212-1449OC." (some "https://pubmed.ncbi.nlm.nih.gov/12738607/")
            role := "limitation"
            supports := #["method", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original conferido: CPIS >6 teve baixa acurácia diagnóstica isolada; incorporar Gram aumentou modestamente o desempenho, sem transformar o escore em padrão-ouro." },
          { id := "cpisTable"
            reference := .publicContext "Ventilator-Associated Pneumonia. Clinical Pulmonary Infection Score table (NCBI/PMC clinical review reproducing the classic six-domain score)." (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC7120513/")
            role := "context"
            supports := #["inputs", "calculation", "thresholds", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Tabela conferida para seis domínios, temperaturas 36,5–38,4/38,5–38,9/≥39 ou ≤36, leucócitos 4.000–11.000 e bandas ≥500, P/F 240, radiografia e cultura, total máximo 12." },
          { id := "atsIdsaHapVap2016"
            reference := .evidence "reference-2" (some "Kalil AC, Metersky ML, Klompas M, et al. Management of Adults With Hospital-acquired and Ventilator-associated Pneumonia. ATS/IDSA Clinical Practice Guideline. Clin Infect Dis. 2016;63:e61–e111.") none
            role := "context"
            supports := #["population", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Página oficial vigente conferida: recomenda critérios clínicos, e não CPIS + critérios clínicos, para decidir início de antibiótico; sugere não usar CPIS para orientar suspensão." },
          { id := "anvisa2026"
            reference := .evidence "reference-3" (some "ANVISA. Nota Técnica GVIMS/GGTES/DIRE3 nº 03/2026. Critérios diagnósticos das IRAS de notificação nacional obrigatória.") none
            role := "context"
            supports := #["population", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Critérios oficiais de PAV conferidos: ventilador por mais de dois dias consecutivos, considerar a partir do D3, e definição nacional própria baseada em imagem, sinais/sintomas e critérios microbiológicos; não adota CPIS como definição de vigilância." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Os seis domínios e o corte >6 correspondem à Tabela 1 e aos resultados do estudo original. A faixa de temperatura entre 36,0 e 36,5 °C continua sem categoria no artigo. A aplicação exige mais de 48 horas de ventilação e a vigilância da Anvisa conta dias de calendário." }
        discrepancies := #[
          { claim := "CPIS >6 confirma PAV ou CPIS ≤6 exclui PAV."
            observed := "O runtime chama >6 apenas de ponto de corte clássico para suspeita e ≤6 de indeterminado; a diretriz ATS/IDSA não recomenda CPIS para iniciar ou suspender antibiótico."
            sources := #["fartoukh2003", "atsIdsaHapVap2016"]
            nature := "Limitação diagnóstica do instrumento histórico, não bug de cálculo."
            humanDecision := "Manter o CPIS somente como adjunto legado se houver justificativa clínica/editorial; não promovê-lo a regra terapêutica." },
          { claim := "O CPIS implementado equivale aos critérios nacionais de PAV da ANVISA."
            observed := "ANVISA exige seu próprio conjunto de critérios de imagem, sinais/sintomas e microbiologia; conta dias de calendário a partir do D1. O formulário pergunta sobre mais de 48 horas completas e o CPIS não integra a definição de vigilância."
            sources := #["anvisa2026"]
            nature := "Instrumento clínico legado e definição de vigilância são entidades distintas."
            humanDecision := "Preservar a separação explícita no produto e em qualquer material de implantação." }
        ] }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escore CPIS (PAV em paciente ventilado)"
    category := "respiratory-oxygenation"
    description := "Escore legado de apoio na suspeita de pneumonia associada à ventilação; não confirma nem exclui PAV"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Pugin J, et al. Am Rev Respir Dis. 1991;143(5 Pt 1):1121-1129, Table 1. https://www.aamr.org.ar/secciones/infecciones_pulmonares/indicecpis.pdf",
      "Kalil AC, et al. Clin Infect Dis. 2016;63(5):e61-e111. https://www.idsociety.org/practice-guideline/hap_vap/",
      "Anvisa. Nota Técnica GVIMS/GGTES/DIRE3 nº 03/2026, critérios diagnósticos de IRAS. https://www.saude.sc.gov.br/index.php/pt/servicos/coordenacao-estadual-de-monitoramento-e-prevencao-de-infeccao-em-servicos-de-saude-cempi/notas-tecnicas-cempi/nota-tecnica-n-03-2026-criterios-de-iras/download"
    ]
    inputSchemaJson := Schema.object #[
      ("isAdult", Schema.boolean),
      ("isMechanicallyVentilated", Schema.boolean),
      ("hasSuspectedVapAfter48Hours", Schema.boolean),
      ("temperature", Schema.stringEnum temperatures.toArray),
      ("leukocytes", Schema.stringEnum leukocytes.toArray),
      ("trachealSecretions", Schema.stringEnum secretions.toArray),
      ("radiograph", Schema.stringEnum radiographs.toArray),
      ("culture", Schema.stringEnum cultures.toArray),
      ("oxygenation", Schema.stringEnum oxygenationKeys.toArray)
    ]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("score", (NumberRange.fromNats 0 12).schema true),
      ("likelihood", Schema.stringEnum #["indeterminate", "above-classic-cutoff"])
    ]
    scoreBands := #[
      { key := "indeterminate", label := "Resultado indeterminado",
        shortLabel := some "Indeterminado", min := 0, max := 6, tone := .info },
      { key := "above-cutoff", label := "Acima do ponto de corte clássico",
        shortLabel := some "Acima", min := 7, max := 12, tone := .warning }
    ]
    evaluate := evaluateJson }

end MedCalc.Calculators.Cpis
