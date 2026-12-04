module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.UrineProteinCreatinine

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "relacao-proteina-creatinina-urinaria-amostra-isolada"
def clinicalVersion := "2.1.0"

def proteinRange := NumberRange.fromNats 0 10000
def creatinineRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 10000⟩

structure Input where
  isAdult : Bool
  isPregnant : Bool
  ratioMgMg : ExactRat

def parseInput (input : Value) : Option Input := do
  let isAdult ← input.getBool? "isAdult"
  let isPregnant ← input.getBool? "isPregnant"
  let protein ← proteinRange.read input "urineProteinMgDl"
  let creatinine ← creatinineRange.read input "urineCreatinineMgDl"
  let ratioMgMg ← (ExactRat.ofJsonNum protein).div? (.ofJsonNum creatinine)
  pure {isAdult, isPregnant, ratioMgMg}

inductive Band where
  | mildOrAbsent | moderate | severe | nephrotic
  deriving DecidableEq

def Band.label : Band → String
  | .mildOrAbsent => "proteinúria total leve ou ausente"
  | .moderate => "proteinúria moderada"
  | .severe => "proteinúria grave"
  | .nephrotic => "proteinúria em faixa nefrótica"

def Band.severity : Band → Severity
  | .mildOrAbsent => .none
  | .moderate => .low
  | .severe => .moderate
  | .nephrotic => .high

def classify (proteinTimes1000 creatinine : ExactRat) : Band :=
  if proteinTimes1000.lt (creatinine.mul (ExactRat.ofNat 200)) then .mildOrAbsent
  else if proteinTimes1000.le (creatinine.mul (ExactRat.ofNat 1000)) then .moderate
  else if proteinTimes1000.le (creatinine.mul (ExactRat.ofNat 3500)) then .severe
  else .nephrotic

def inMgPerGram (ratioMgMg : ExactRat) : ExactRat :=
  ratioMgMg.mul (.ofNat 1000)

theorem mg_per_gram_is_thousandfold (ratio : ExactRat) :
    (inMgPerGram ratio).num = 1000 * ratio.num ∧ (inMgPerGram ratio).den = ratio.den := by
  simp [inMgPerGram, ExactRat.mul, ExactRat.ofNat, Int.mul_comm]

theorem ratio_from_positive_creatinine (protein creatinine ratio : ExactRat)
    (positive : 0 < creatinine.num) (computed : protein.div? creatinine = some ratio) :
    (ratio.mul creatinine).eqVal protein :=
  ExactRat.div?_mul_of_pos protein creatinine ratio positive computed

def calculate (input : Input) : SimpleClinicalResult :=
  let ratioMgG := inMgPerGram input.ratioMgMg
  let shownMgMg := input.ratioMgMg.roundToJsonNum 3
  let shownMgG := ratioMgG.roundToJsonNum 1
  let band := classify ratioMgG (.ofNat 1)
  let warnings : Array ClinicalWarning := #[
    { level := .info
      message := "Use proteína e creatinina urinárias da mesma amostra isolada e nas mesmas bases de concentração." },
    { level := .info
      message := "Variações na excreção de creatinina podem superestimar ou subestimar a RPC. Se o resultado for discordante ou mudar conduta, confirme em amostra temporizada supervisionada." },
    { level := .info
      message := "A correlação original com a proteinúria de 24 horas foi validada em função renal estável; interprete com cautela quando a função renal estiver mudando rapidamente." }]
  let warnings := if band = .nephrotic then
    warnings.push
      { level := .caution
        message := "Faixa nefrótica de proteinúria não confirma síndrome nefrótica isoladamente; avalie albumina sérica, edema, perfil lipídico, sedimento e etiologia." }
    else warnings
  { title := "Relação proteína/creatinina"
    value := .num shownMgG
    unit := some "mg/g"
    tone := if band = .mildOrAbsent then .success else .warning
    metrics := some #[{ label := "Relação proteína/creatinina", value := .num shownMgMg, unit := some "mg/mg" }]
    interpretation :=
      { severity := band.severity
        summary := s!"Relação proteína/creatinina {shownMgG.toString} mg/g: {band.label}."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Repita achados positivos, preferencialmente em primeira urina da manhã, e interprete com sedimento urinário, função renal e contexto clínico.",
          "Para rastrear e estratificar DRC em adultos, priorize a relação albumina/creatinina (RAC); a RPC mede proteína total e não substitui a RAC."]
        warnings }
    extraFields := #[("ratioMgMg", .num shownMgMg), ("ratioMgG", .num shownMgG)] }

theorem mild_includes_only_below_200 (scaledProtein creatinine : ExactRat) :
    classify scaledProtein creatinine = .mildOrAbsent ↔
      scaledProtein.ltProp (creatinine.mul (ExactRat.ofNat 200)) := by
  cases below : scaledProtein.lt (creatinine.mul (ExactRat.ofNat 200))
  · cases moderate : scaledProtein.le (creatinine.mul (ExactRat.ofNat 1000)) <;>
      cases severe : scaledProtein.le (creatinine.mul (ExactRat.ofNat 3500)) <;>
      simp [classify, below, moderate, severe] <;>
      simpa [ExactRat.lt, ExactRat.ltProp] using below
  · simp [classify, below]
    simpa [ExactRat.lt, ExactRat.ltProp] using below

theorem nephrotic_requires_above_3500 (scaledProtein creatinine : ExactRat)
    (below200 : scaledProtein.lt (creatinine.mul (ExactRat.ofNat 200)) = false)
    (atMost1000 : scaledProtein.le (creatinine.mul (ExactRat.ofNat 1000)) = false) :
    classify scaledProtein creatinine = .nephrotic ↔
      ¬ scaledProtein.leProp (creatinine.mul (ExactRat.ofNat 3500)) := by
  cases atMost : scaledProtein.le (creatinine.mul (ExactRat.ofNat 3500)) <;>
    simp [classify, below200, atMost1000, atMost] <;>
    simpa [ExactRat.le, ExactRat.leProp] using atMost

theorem consultation_bands_of_exact_ratio (input : Input) :
    let r := inMgPerGram input.ratioMgMg
    ((calculate input).interpretation.severity = .none ↔ r.ltProp (ExactRat.ofNat 200)) ∧
    ((calculate input).interpretation.severity = .low ↔ (ExactRat.ofNat 200).leProp r ∧ r.leProp (ExactRat.ofNat 1000)) ∧
    ((calculate input).interpretation.severity = .moderate ↔ (ExactRat.ofNat 1000).ltProp r ∧ r.leProp (ExactRat.ofNat 3500)) ∧
    ((calculate input).interpretation.severity = .high ↔ (ExactRat.ofNat 3500).ltProp r) := by
  change ((classify _ _).severity = .none ↔ _) ∧ ((classify _ _).severity = .low ↔ _) ∧
    ((classify _ _).severity = .moderate ↔ _) ∧ ((classify _ _).severity = .high ↔ _)
  generalize inMgPerGram input.ratioMgMg = r
  have positive := r.denPos
  simp [classify, ExactRat.lt, ExactRat.le, ExactRat.ltProp, ExactRat.leProp, ExactRat.ofNat, ExactRat.mul]
  split <;> (try split) <;> (try split) <;> simp [Band.severity] <;> omega

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["positive_measured_creatinine_in_accepted_ratio", "adult_nonpregnant_result_required",
      "exact_ratio_and_unit_conversion", "below_200_mg_g", "strict_nephrotic_cutoff_after_lower_bands", "consultation_bands_of_exact_ratio"]
    unverifiedScope := #[
      "The adult total-protein bands follow the 2026 SBN published recommendations, Table 3, with a separate nephrotic context label. These are distinct from KDIGO ACR stages.",
      "The ratio, unit conversion and category comparisons use exact decimal arithmetic, with rounding only for display. The calculator does not validate sampling or diagnose nephrotic syndrome."] }

def evaluate (input : Value) : Value :=
  let invalid := errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
  match parseInput input with
  | none => invalid "Confirme população adulta não gestante e informe proteína e creatinina urinárias plausíveis em mg/dL."
  | some parsed =>
    if !parsed.isAdult then
      invalid "Esta interpretação usa faixas de adultos. Crianças exigem limites ajustados à idade e ao contexto renal."
    else if parsed.isPregnant then
      invalid "Na gestação, use o protocolo obstétrico: a FEBRASGO considera relação P/C >=0,3 no contexto diagnóstico de pré-eclâmpsia. Esta classificação renal geral não se aplica."
    else okEnvelope calculatorId clinicalVersion verification (calculate parsed).toJson

theorem parsed_ratio_uses_positive_urinary_creatinine (json : Value) (input : Input)
    (parsed : parseInput json = some input) :
    ∃ protein creatinine : JsonNum,
      proteinRange.read json "urineProteinMgDl" = some protein ∧
      json.getNum? "urineCreatinineMgDl" = some creatinine ∧ 0 < (ExactRat.ofJsonNum creatinine).num ∧
      (ExactRat.ofJsonNum protein).div? (.ofJsonNum creatinine) = some input.ratioMgMg := by
  simp only [parseInput, Option.bind_eq_bind, Option.bind_eq_some_iff, Option.pure_def, Option.some.injEq] at parsed
  obtain ⟨_, _, _, _, protein, hprotein, creatinine, hcreatinine, _, division, rfl⟩ := parsed
  cases provided : json.getNum? "urineCreatinineMgDl" with
  | none => simp [NumberRange.read, provided] at hcreatinine
  | some measured =>
    simp [NumberRange.read, provided] at hcreatinine
    obtain ⟨⟨minimum, _⟩, rfl⟩ := hcreatinine
    refine ⟨protein, measured, hprotein, rfl, ?_, division⟩
    have lower := (ExactRat.le_iff_leProp _ _).mp minimum
    change 1 * ((ExactRat.ofJsonNum measured).den : Int) ≤ (ExactRat.ofJsonNum measured).num * 10 at lower
    have positiveDenominator := (ExactRat.ofJsonNum measured).denPos
    omega

theorem result_requires_adult_and_not_pregnant (json : Value) (input : Input)
    (parsed : parseInput json = some input) :
    (evaluate json).getBool? "ok" = some true ↔ input.isAdult = true ∧ input.isPregnant = false := by
  have failed (message : String) :
      (errorEnvelope calculatorId clinicalVersion "INVALID_INPUT" message).getBool? "ok" = some false := by rfl
  have succeeded :
      (okEnvelope calculatorId clinicalVersion verification (calculate input).toJson).getBool? "ok" = some true := by rfl
  cases adult : input.isAdult <;> cases pregnant : input.isPregnant <;>
    simp [evaluate, parsed, adult, pregnant, failed, succeeded]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Ginsberg JM, Chang BS, Matarese RA, Garella S. Use of single voided urine samples to estimate quantitative proteinuria. N Engl J Med. 1983;309:1543–1546. DOI: 10.1056/NEJM198312223092503."
        url := "https://pubmed.ncbi.nlm.nih.gov/6656849/"
        version := "1983" },
      { id := "ref-2"
        citation := "Samaan F, et al. Recomendações da Sociedade Brasileira de Nefrologia para o manejo da doença renal crônica na atenção primária à saúde. Braz J Nephrol. 2026;48:e20260093. Tabela 3. DOI: 10.1590/2175-8239-JBN-2026-0093pt."
        url := "https://www.scielo.br/j/jbn/a/WL7s6v8JmSF5FdPVtgqWbsh/?lang=pt"
        version := "Publicação definitiva, 2026, Tabela 3" },
      { id := "ref-3"
        citation := "KDIGO. Clinical Practice Guideline for the Evaluation and Management of Chronic Kidney Disease. 2024."
        url := "https://kdigo.org/guidelines/ckd-evaluation-and-management/"
        version := "2024" },
      { id := "febrasgo"
        citation := "FEBRASGO. Hipertensão arterial crônica e gravidez. Femina. 2025;53(2):117–123. Quadro 2."
        url := "https://www.febrasgo.org.br/media/k2/attachments/FeminaZn2ZdeZ2025.pdf"
        version := "2025, Quadro 2, p. 119" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Relação proteína/creatinina urinária. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/relacao-proteina-creatinina-urinaria-amostra-isolada.md", sha256 := "ebad3f4372c5bc805dcc41796998766576efed5b76e7b38c5d16b4f5159d60aa" } }
    ]
    claims := #[
      { id := "protein-creatinine-ratio"
        kind := .formula
        statement := "RPC é proteína total urinária dividida por creatinina urinária da mesma amostra na mesma base de concentração; mg/mg é convertido em mg/g multiplicando por 1.000."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, métodos: concentração de proteína dividida pela concentração de creatinina na amostra isolada" }, { sourceId := "ref-2", locator := "Tabela 3, linha RPC (g/g); seção avaliação da albuminúria e proteinúria" }]
        declarations := #["MedCalc.Calculators.UrineProteinCreatinine.calculate", "MedCalc.Calculators.UrineProteinCreatinine.parseInput"]
        theorems := #["MedCalc.Calculators.UrineProteinCreatinine.ratio_from_positive_creatinine", "MedCalc.Calculators.UrineProteinCreatinine.mg_per_gram_is_thousandfold"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: As concentrações precisam usar a mesma base. Um g/g é numericamente igual a um mg/mg e a 1.000 mg/g. A proteinúria de 24 h e a relação albumina/creatinina são medidas distintas." },
      { id := "original-nephrotic-boundary"
        kind := .classification
        statement := "O resumo original define relação >3,5 mg/mg como faixa nefrótica em função renal estável e <0,2 mg/mg como dentro dos limites normais."
        sources := #[{ sourceId := "ref-1", locator := "Resumo, última frase: stable renal function e limites de protein/creatinine ratio" }]
        declarations := #["MedCalc.Calculators.UrineProteinCreatinine.classify"]
        theorems := #["MedCalc.Calculators.UrineProteinCreatinine.mild_includes_only_below_200", "MedCalc.Calculators.UrineProteinCreatinine.nephrotic_requires_above_3500"]
        support := .sourceVerified
        notes := "Resumo do registro PubMed 6656849 lido em 2026-11-21. Confirma os dois operadores estritos; não confirma as faixas intermediárias posteriores nem diagnostica síndrome nefrótica." },
      { id := "consultation-bands"
        kind := .classification
        statement := "A Tabela 3 da SBN classifica a RPC 0,2–1,0 g/g como moderada e >1,0 g/g como severa. A faixa nefrótica >3,5 g/g vem do estudo de Ginsberg."
        sources := #[{ sourceId := "ref-2", locator := "Tabela 3, Equivalência entre os métodos de avaliação da proteinúria, linha RPC (g/g)" }, { sourceId := "ref-1", locator := "Resumo, relação >3,5 na faixa nefrótica" }]
        declarations := #["MedCalc.Calculators.UrineProteinCreatinine.classify", "MedCalc.Calculators.UrineProteinCreatinine.Band.label"]
        theorems := #["MedCalc.Calculators.UrineProteinCreatinine.consultation_bands_of_exact_ratio"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21: A publicação definitiva da SBN conserva os limites <0,2, 0,2 a 1 e >1,0 g/g. A subdivisão da última faixa acima de 3,5 é a de Ginsberg. A classificação usa a razão antes do arredondamento. Os valores exatos de 200 e 1.000 mg/g pertencem à faixa moderada e 3.500 mg/g à faixa grave." },
      { id := "adult-nonpregnant-domain"
        kind := .domain
        statement := "O fluxo restringe-se a adultos não gestantes, proteína total em vez de albumina e denominador positivo; não aplica limites obstétricos ou pediátricos."
        sources := #[{ sourceId := "documentation-1", locator := "Excluded populations" }, { sourceId := "febrasgo", locator := "Quadro 2, p. 119, linha Proteinúria no diagnóstico de pré-eclâmpsia sobreposta" }]
        declarations := #["MedCalc.Calculators.UrineProteinCreatinine.proteinRange", "MedCalc.Calculators.UrineProteinCreatinine.creatinineRange", "MedCalc.Calculators.UrineProteinCreatinine.parseInput", "MedCalc.Calculators.UrineProteinCreatinine.evaluate"]
        theorems := #["MedCalc.Calculators.UrineProteinCreatinine.parsed_ratio_uses_positive_urinary_creatinine", "MedCalc.Calculators.UrineProteinCreatinine.result_requires_adult_and_not_pregnant"]
        support := .projectDecision
        notes := "A prova liga a divisão à creatinina urinária positiva lida pelo formulário. Depois da leitura dos campos, o resultado exige confirmação de adulto e ausência de gestação. A origem das duas medidas na mesma amostra deve ser conferida na coleta." }
    ]
    publicDocs := #[
      { method := "Relação proteína total/creatinina (RPC) em amostra urinária isolada, convertida de mg/mg para mg/g e classificada por faixas de proteinúria total em adulto não gestante."
        population := "Adulto explicitamente confirmado e não gestante. O avaliador bloqueia pediatria e gestação em vez de aplicar as faixas renais gerais a populações com critérios próprios."
        variant := "Usa proteína total (RPC), não albumina (RAC); faixas <0,2, 0,2–1,0 e >1,0 g/g da Tabela 3 da SBN de 2026, subdividindo >1,0 em grave até 3,5 e nefrótica somente acima de 3,5 mg/mg pelo estudo de Ginsberg."
        calculation := "RPC mg/mg = proteína urinária/creatinina urinária. RPC mg/g = mg/mg × 1000. A classificação compara os valores decimais exatos contra os pontos de corte. A interface mostra mg/mg com três casas e mg/g com uma casa."
        thresholds := "<200 mg/g: proteinúria total leve ou ausente; 200–1000 mg/g inclusive: moderada; >1000–3500 mg/g inclusive: grave; >3500 mg/g: faixa nefrótica. O ponto >3,5 mg/mg, e não ≥3,5, segue a redação do estudo original; o valor exato 3500 permanece na faixa grave."
        interpretation := "RPC quantifica proteína total e não substitui RAC para rastreamento/estratificação rotineira de DRC em adultos. Achados positivos devem ser confirmados, preferencialmente em primeira urina da manhã, e interpretados com sedimento, função renal e contexto."
        limitations := "Variação na excreção de creatinina pode superestimar/subestimar a razão; função renal instável limita a correlação histórica com 24 h. Faixa nefrótica de proteinúria não confirma síndrome nefrótica."
        inputs := #[
          { label := "Confirmação de população adulta", unit := "Sim/Não explícito", notes := some "Não é inferida de outros exames" },
          { label := "Gestação atual", unit := "Sim/Não explícito" },
          { label := "Proteína urinária", unit := "mg/dL", notes := some "Da mesma amostra que a creatinina" },
          { label := "Creatinina urinária", unit := "mg/dL", notes := some "Da mesma amostra; deve ser >0" }
        ]
        sources := #[
          { id := "ginsberg1983"
            reference := .evidence "ref-1" none none
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "interpretation", "limitations"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-01"
            checkNote := "Resumo original conferido: correlação da RPC isolada com coleta temporizada em função renal estável, <0,2 mg/mg dentro da normalidade e >3,5 mg/mg como faixa nefrótica." },
          { id := "sbnCkd2026"
            reference := .evidence "ref-2" (some "Samaan F, et al. Recomendações da Sociedade Brasileira de Nefrologia para o manejo da doença renal crônica na atenção primária à saúde. Braz J Nephrol. 2026;48:e20260093. Tabela 3.") none
            role := "context"
            supports := #["method", "thresholds", "interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "A Tabela 3 das recomendações publicadas em 2026 classifica como leve/ausente RPC <0,2 g/g, moderada 0,2–1,0 e severa >1,0." },
          { id := "kdigo2024"
            reference := .publicContext "KDIGO 2024 Clinical Practice Guideline for the Evaluation and Management of Chronic Kidney Disease. Kidney Int. 2024;105(Suppl 4S):S117–S314." (some "https://kdigo.org/wp-content/uploads/2024/03/KDIGO-2024-CKD-Guideline.pdf")
            role := "context"
            supports := #["population", "inputs", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-01"
            checkNote := "Trechos de amostragem conferidos: RAC é preferida para detecção de DRC em adultos; RPC em amostra aleatória/manhã correlaciona com coleta de 24 h; primeira urina da manhã é preferível e positivos devem ser confirmados." },
          { id := "febrasgo2025"
            reference := .evidence "febrasgo" (some "FEBRASGO. Hipertensão arterial crônica e gravidez. Femina. 2025;53(2):117–123. Quadro 2, p. 119.") none
            role := "context"
            supports := #["population", "thresholds", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Quadro diagnóstico conferido: proteinúria ≥300 mg/24 h ou relação P/C ≥0,3 no contexto de pré-eclâmpsia, justificando não reutilizar as faixas renais gerais na gestação." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Ginsberg documenta o cálculo e os limites <0,2 e >3,5 mg/mg. As faixas intermediárias constam da Tabela 3 das recomendações publicadas pela SBN. A orientação sobre RAC, coleta matinal e confirmação segue a KDIGO." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Relação proteína/creatinina urinária"
    category := "renal-electrolytes-acid-base"
    description := "Relação de proteína total por creatinina em amostra isolada de adulto não gestante."
    clinicalVersion
    verification
    references := #[
      "Ginsberg JM, Chang BS, Matarese RA, Garella S. Use of single voided urine samples to estimate quantitative proteinuria. N Engl J Med. 1983;309:1543–1546. DOI: 10.1056/NEJM198312223092503.",
      "Samaan F, et al. Recomendações da Sociedade Brasileira de Nefrologia para o manejo da doença renal crônica na atenção primária à saúde. Braz J Nephrol. 2026;48:e20260093. Tabela 3. DOI: 10.1590/2175-8239-JBN-2026-0093pt.",
      "KDIGO. Clinical Practice Guideline for the Evaluation and Management of Chronic Kidney Disease. 2024.",
      "FEBRASGO. Hipertensão arterial crônica e gravidez. Femina. 2025;53(2):117–123. Quadro 2."
    ]
    inputSchemaJson := Schema.object #[
      ("isAdult", Schema.boolean), ("isPregnant", Schema.boolean),
      ("urineProteinMgDl", proteinRange.schema), ("urineCreatinineMgDl", creatinineRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("ratioMgMg", (NumberRange.fromNats 0 100000).schema),
      ("ratioMgG", (NumberRange.fromNats 0 100000000).schema)]
    evaluate }

end MedCalc.Calculators.UrineProteinCreatinine
