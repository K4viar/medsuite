module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Rockall

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "rockall-hda"
def clinicalVersion := "2.0.1"

structure Definition where
  key : String
  label : String
  points : Nat

inductive Age where
  | underSixty | sixtyToSeventyNine | eightyOrMore

def Age.definition : Age → Definition
  | .underSixty => ⟨"under-60", "<60 anos", 0⟩
  | .sixtyToSeventyNine => ⟨"60-79", "60-79 anos", 1⟩
  | .eightyOrMore => ⟨"80-plus", "≥80 anos", 2⟩

private def ageValues : Array Age := #[.underSixty, .sixtyToSeventyNine, .eightyOrMore]

inductive Shock where
  | none | tachycardia | hypotension

def Shock.definition : Shock → Definition
  | .none => ⟨"none", "Sem choque (FC <100 bpm e PAS ≥100 mmHg)", 0⟩
  | .tachycardia => ⟨"tachycardia", "Taquicardia (FC ≥100 bpm e PAS ≥100 mmHg)", 1⟩
  | .hypotension => ⟨"hypotension", "Hipotensão (PAS <100 mmHg)", 2⟩

private def shockValues : Array Shock := #[.none, .tachycardia, .hypotension]

inductive Comorbidity where
  | none | cardiacOrMajor | renalLiverOrDisseminatedMalignancy

def Comorbidity.definition : Comorbidity → Definition
  | .none => ⟨"none", "Sem comorbidade maior", 0⟩
  | .cardiacOrMajor =>
    ⟨"cardiac-or-major", "Insuficiência cardíaca, cardiopatia isquêmica ou comorbidade maior", 2⟩
  | .renalLiverOrDisseminatedMalignancy =>
    ⟨"renal-liver-metastatic", "Insuficiência renal/hepática ou malignidade disseminada", 3⟩

private def comorbidityValues : Array Comorbidity := #[.none, .cardiacOrMajor, .renalLiverOrDisseminatedMalignancy]

inductive Diagnosis where
  | malloryOrNoLesion | other | upperGiMalignancy

def Diagnosis.definition : Diagnosis → Definition
  | .malloryOrNoLesion =>
    ⟨"mallory-no-lesion", "Mallory-Weiss; ou nenhuma lesão identificada e nenhum estigma de sangramento recente", 0⟩
  | .other => ⟨"other", "Outro diagnóstico", 1⟩
  | .upperGiMalignancy => ⟨"upper-gi-malignancy", "Malignidade do trato GI alto", 2⟩

private def diagnosisValues : Array Diagnosis := #[.malloryOrNoLesion, .other, .upperGiMalignancy]

inductive Stigmata where
  | noneOrDarkSpot | major

def Stigmata.definition : Stigmata → Definition
  | .noneOrDarkSpot => ⟨"none-dark-spot", "Sem estigmas ou mancha escura", 0⟩
  | .major => ⟨"major", "Sangue no TGI alto, coágulo aderido, vaso visível ou vaso com sangramento em jato", 2⟩

private def stigmataValues : Array Stigmata := #[.noneOrDarkSpot, .major]

structure ClinicalInputs where
  age : Age
  shock : Shock
  comorbidity : Comorbidity

inductive Input where
  | preEndoscopy (clinical : ClinicalInputs)
  | complete (clinical : ClinicalInputs) (diagnosis : Diagnosis) (stigmata : Stigmata)

private def parseChoice (json : Value) (field : String) (values : Array α) (definition : α → Definition) : Option α := do
  let key ← json.getStr? field
  values.find? (fun option => (definition option).key == key)

def parseInput (json : Value) : Option Input := do
  if json.getBool? "isAdult" != some true then none
  else
    let age ← parseChoice json "age" ageValues Age.definition
    let shock ← parseChoice json "shock" shockValues Shock.definition
    let comorbidity ← parseChoice json "comorbidity" comorbidityValues Comorbidity.definition
    let clinical := ClinicalInputs.mk age shock comorbidity
    match json.getStr? "phase" with
    | some "pre-endoscopy" => some (.preEndoscopy clinical)
    | some "complete" => do
      let diagnosis ← parseChoice json "diagnosis" diagnosisValues Diagnosis.definition
      let stigmata ← parseChoice json "stigmata" stigmataValues Stigmata.definition
      return .complete clinical diagnosis stigmata
    | _ => none

theorem parseInput_requires_adult_confirmation (json : Value)
    (unconfirmedAdult : json.getBool? "isAdult" ≠ some true) :
    parseInput json = none := by
  simp [parseInput, unconfirmedAdult]

private def parseClinicalSchema (values : Array α) (definition : α → Definition) : Value :=
  Schema.stringEnum (values.map (fun option => (definition option).key))

def preEndoscopyScore (clinical : ClinicalInputs) : Nat :=
  clinical.age.definition.points + clinical.shock.definition.points + clinical.comorbidity.definition.points

def completeScore (clinical : ClinicalInputs) (diagnosis : Diagnosis) (stigmata : Stigmata) : Nat :=
  preEndoscopyScore clinical + diagnosis.definition.points + stigmata.definition.points

theorem pre_endoscopy_at_most_seven (clinical : ClinicalInputs) : preEndoscopyScore clinical ≤ 7 := by
  have age : clinical.age.definition.points ≤ 2 := by cases clinical.age <;> decide
  have shock : clinical.shock.definition.points ≤ 2 := by cases clinical.shock <;> decide
  have comorbidity : clinical.comorbidity.definition.points ≤ 3 := by cases clinical.comorbidity <;> decide
  unfold preEndoscopyScore
  omega

theorem complete_at_most_eleven (clinical : ClinicalInputs) (diagnosis : Diagnosis) (stigmata : Stigmata) :
    completeScore clinical diagnosis stigmata ≤ 11 := by
  have pre := pre_endoscopy_at_most_seven clinical
  have diagnosisBound : diagnosis.definition.points ≤ 2 := by cases diagnosis <;> decide
  have stigmataBound : stigmata.definition.points ≤ 2 := by cases stigmata <;> decide
  unfold completeScore
  omega

theorem major_stigmata_add_two (clinical : ClinicalInputs) (diagnosis : Diagnosis) :
    completeScore clinical diagnosis .major = completeScore clinical diagnosis .noneOrDarkSpot + 2 := by
  simp [completeScore, Stigmata.definition]

theorem no_endoscopic_points_matches_subtotal (clinical : ClinicalInputs) :
    completeScore clinical .malloryOrNoLesion .noneOrDarkSpot = preEndoscopyScore clinical := by
  simp [completeScore, Diagnosis.definition, Stigmata.definition]

inductive RiskBand where
  | low | intermediate | high
  deriving DecidableEq

def classify (points : Nat) : RiskBand :=
  if points ≤ 2 then .low else if points ≤ 7 then .intermediate else .high

def RiskBand.key : RiskBand → String
  | .low => "low"
  | .intermediate => "intermediate"
  | .high => "high"

def RiskBand.label : RiskBand → String
  | .low => "baixo risco (0–2)"
  | .intermediate => "risco intermediário (3–7)"
  | .high => "alto risco (≥8)"

def RiskBand.tone : RiskBand → Tone
  | .low => .info
  | .intermediate => .warning
  | .high => .danger

def RiskBand.severity : RiskBand → Severity
  | .low => .low
  | .intermediate => .moderate
  | .high => .high

def RiskBand.recommendation : RiskBand → String
  | .low => "Faixa prognóstica original de menor risco; não use como regra isolada de alta."
  | .intermediate => "Risco prognóstico intermediário; integre com estabilidade, ressuscitação, achados endoscópicos e protocolo local."
  | .high => "Risco prognóstico alto; alinhe monitorização e tratamento ao quadro clínico e ao protocolo local."

theorem complete_risk_bands (points : Nat) :
    (classify points = .low ↔ points ≤ 2) ∧
    (classify points = .intermediate ↔ 3 ≤ points ∧ points ≤ 7) ∧
    (classify points = .high ↔ 8 ≤ points) := by
  unfold classify
  split <;> (try split) <;> (simp_all <;> omega)

private def item (label : String) (scored : Definition) : BreakdownItem :=
  { label, value := .str scored.label, points := some (JsonNum.ofNat scored.points) }

private def preEndoscopyBreakdown (clinical : ClinicalInputs) : Array BreakdownItem := #[
  item "Idade" clinical.age.definition,
  item "Choque" clinical.shock.definition,
  item "Comorbidade" clinical.comorbidity.definition
]

def calculate : Input → SimpleClinicalResult
  | .preEndoscopy clinical =>
    let points := preEndoscopyScore clinical
    { title := "Rockall pré-endoscópico"
      value := .num (JsonNum.ofNat points)
      unit := some "pontos"
      tone := .info
      metrics := some #[{ label := "Etapa", value := .str "sem dados endoscópicos" }]
      breakdown := some (preEndoscopyBreakdown clinical)
      interpretation :=
        { severity := .none
          summary := s!"Rockall pré-endoscópico {points}/7: subtotal prognóstico sem classificação de alta segura."
          recommendationLevel := .notApplicable
          recommendations := #[
            "Para identificar pacientes de muito baixo risco antes da endoscopia, diretrizes atuais recomendam o Glasgow-Blatchford."
          ]
          warnings := #[
            { level := .caution
              message := "Não extrapole as faixas do Rockall completo para este subtotal nem preencha diagnóstico ou estigmas ainda desconhecidos." }
          ] }
      extraFields := #[
        ("phase", .str "pre-endoscopy"),
        ("preEndoscopyScore", Value.ofNat points),
        ("riskBand", .str "not-classified")
      ] }
  | .complete clinical diagnosis stigmata =>
    let pre := preEndoscopyScore clinical
    let points := completeScore clinical diagnosis stigmata
    let risk := classify points
    { title := "Rockall completo"
      value := .num (JsonNum.ofNat points)
      unit := some "pontos"
      tone := risk.tone
      metrics := some #[{ label := "Rockall pré-endoscópico", value := .num (JsonNum.ofNat pre), unit := some "pontos" }]
      breakdown := some (preEndoscopyBreakdown clinical ++ #[
        item "Diagnóstico endoscópico" diagnosis.definition,
        item "Estigmas de sangramento recente" stigmata.definition
      ])
      interpretation :=
        { severity := risk.severity
          summary := s!"Rockall completo {points}/11: {risk.label}."
          recommendationLevel := if risk = .high then .recommend else .consider
          recommendations := #[risk.recommendation]
          warnings := #[
            { level := .caution
              message := "O Rockall completo estima prognóstico após endoscopia; não define sozinho alta, momento da endoscopia ou terapia hemostática." }
          ] }
      extraFields := #[
        ("phase", .str "complete"),
        ("preEndoscopyScore", Value.ofNat pre),
        ("completeScore", Value.ofNat points),
        ("riskBand", .str risk.key)
      ] }

theorem pre_endoscopy_reports_no_complete_score_or_risk_band (clinical : ClinicalInputs) :
    (calculate (.preEndoscopy clinical)).toJson.getField? "completeScore" = none ∧
    (calculate (.preEndoscopy clinical)).toJson.getStr? "riskBand" = some "not-classified" :=
  ⟨rfl, rfl⟩

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "requires_explicit_adult_confirmation",
      "pre_and_complete_score_bounds_at_seven_and_eleven",
      "major_stigmata_add_two_points",
      "zero_endoscopic_points_preserve_the_clinical_subtotal",
      "complete_score_bands_at_three_and_eight",
      "pre_endoscopy_output_omits_complete_score_and_classification"
    ]
    unverifiedScope := #[
      "The caller determines shock, comorbidity, endoscopic diagnosis, and stigmata. Table 8 includes blood in the upper GI tract, adherent clot, a visible or spurting vessel.",
      "Original risk groups and their external validation support prognosis. Disposition and hemostatic therapy require clinical assessment."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe todos os domínios do Rockall."

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Rockall TA, et al. Gut. 1996;38(3):316-321, Table V. DOI: 10.1136/gut.38.3.316"
        url := "https://doi.org/10.1136/gut.38.3.316"
        version := "1996" },
      { id := "ref-2"
        citation := "Enns RA, et al. World J Gastroenterol. 2006;12(48):7779-7785, Table 2. DOI: 10.3748/wjg.v12.i48.7779"
        url := "https://doi.org/10.3748/wjg.v12.i48.7779"
        version := "2006" },
      { id := "ref-3"
        citation := "NICE CG141. Acute upper gastrointestinal bleeding in over 16s, 1.1.1–1.1.2. https://www.nice.org.uk/guidance/cg141/chapter/Recommendations"
        url := "https://www.nice.org.uk/guidance/cg141/chapter/Recommendations"
        version := "NICE CG141, 2012, atualização de agosto de 2016, seção 1.1" },
      { id := "nice-table"
        citation := "NICE CG141. Acute upper gastrointestinal bleeding: full guideline, Table 8."
        url := "https://www.nice.org.uk/guidance/cg141/documents/acute-upper-gi-bleeding-full-guideline2"
        version := "2012" }
    ]
    claims := #[
      { id := "pre-and-complete"
        kind := .formula
        statement := "O Rockall pré-endoscopia soma idade, choque e comorbidades, máximo 7; o completo acrescenta diagnóstico e estigmas endoscópicos, máximo 11."
        sources := #[{ sourceId := "nice-table", locator := "Tabela 8, página 44" }]
        declarations := #["MedCalc.Calculators.Rockall.preEndoscopyScore", "MedCalc.Calculators.Rockall.completeScore"]
        theorems := #["MedCalc.Calculators.Rockall.pre_endoscopy_at_most_seven", "MedCalc.Calculators.Rockall.complete_at_most_eleven", "MedCalc.Calculators.Rockall.major_stigmata_add_two"]
        support := .sourceVerified
        notes := "A tabela 8 do NICE confirma os pesos. O item endoscópico distingue sangue no trato GI alto, coágulo aderido e vaso visível ou com sangramento em jato. Os máximos 7 e 11 decorrem da soma dos máximos por domínio." },
      { id := "complete-bands"
        kind := .classification
        statement := "As faixas ≤2, 3–7 e ≥8 são aplicadas apenas ao escore completo; o parcial não recebe a classificação do completo."
        sources := #[{ sourceId := "ref-2", locator := "Tabela 2" }]
        declarations := #["MedCalc.Calculators.Rockall.classify", "MedCalc.Calculators.Rockall.calculate"]
        theorems := #["MedCalc.Calculators.Rockall.complete_risk_bands", "MedCalc.Calculators.Rockall.pre_endoscopy_reports_no_complete_score_or_risk_band"]
        support := .sourceVerified
        notes := "Enns apresenta ≤2 e ≥8 nos extremos da tabela 2 e os pontos 3 a 7 individualmente. A apresentação os agrega como faixa intermediária e reserva a classificação para o escore completo." },
      { id := "clinical-use"
        kind := .recommendation
        statement := "No sangramento digestivo alto de adultos, NICE orienta Glasgow-Blatchford inicialmente e Rockall completo depois da endoscopia."
        sources := #[{ sourceId := "ref-3", locator := "Recomendação 1.1.1" }]
        declarations := #["MedCalc.Calculators.Rockall.parseInput", "MedCalc.Calculators.Rockall.calculate"]
        theorems := #["MedCalc.Calculators.Rockall.parseInput_requires_adult_confirmation"]
        support := .sourceVerified
        notes := "A recomendação 1.1.1 publicada pelo NICE indica GBS na primeira avaliação e Rockall completo após endoscopia. A confirmação de idade adulta é uma decisão do aplicativo." }
    ]
    publicDocs := #[
      { toolId := some "rockall-hda"
        method := "Rockall com duas etapas separadas: pré-endoscópica e completa."
        population := "Adultos confirmados com HDA; o estudo original incluiu maiores de 16 anos, mas o aplicativo restringe a adultos."
        variant := "Rockall clínico e completo no mesmo instrumento, sem confundir subtotal com total."
        calculation := "Idade 0/1/2, choque 0/1/2 e comorbidade 0/2/3 produzem subtotal 0–7. A etapa completa acrescenta diagnóstico 0/1/2 e estigmas 0/2, com total 0–11."
        thresholds := "Pré-endoscópico não classificado; completo 0–2 baixo, 3–7 intermediário e ≥8 alto."
        interpretation := "Prognóstico após endoscopia; faixa baixa não autoriza alta isolada."
        limitations := "Não imputar achados endoscópicos desconhecidos. O resumo primário acessível não permitiu conferir todas as faixas 3–7 e ≥8."
        inputs := #[
          { label := "Fase", unit := "pré-endoscópica ou completa" },
          { label := "Idade, choque e comorbidade", unit := "categorias", notes := some "Idade <60, 60–79 ou ≥80; choque definido por FC/PAS" },
          { label := "Diagnóstico e estigmas endoscópicos", unit := "categorias", notes := some "Obrigatórios apenas na fase completa" }
        ]
        sources := #[
          { id := "nice-tabela8"
            reference := .publicContext "NICE CG141. Acute upper gastrointestinal bleeding, diretriz integral, tabela 8." (some "https://www.nice.org.uk/guidance/cg141/resources/full-guideline-pdf-186534541")
            role := "definition"
            supports := #["inputs", "calculation", "thresholds"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Comparados os cinco grupos de critérios. Os estigmas maiores incluem sangue no trato digestivo alto, coágulo aderido, vaso visível ou vaso em jato." },
          { id := "rockall1996"
            reference := .publicContext "Rockall TA, et al. Gut. 1996;38:316–321." (some "https://pubmed.ncbi.nlm.nih.gov/8675081/")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário conferido: idade>16 na coorte, componentes clínicos/endoscópicos e mortalidade. Integral PMC não acessível por verificação do navegador; faixas completas não rechecadas." },
          { id := "barkun2019"
            reference := .publicContext "Barkun AN, et al. International Consensus Group. Ann Intern Med. 2019;171:805–822." (some "https://pmc.ncbi.nlm.nih.gov/articles/PMC7233308/")
            role := "context"
            supports := #["interpretation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Trechos primários indexados da Tabela 1, recomendaçõesA2 a/A2 b, conferidos: GBS≤1 para muito baixo risco e recomendação contra AIMS65 para seleção de alta." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Os pesos foram comparados com a Tabela 8 do NICE e as faixas do escore completo com a Tabela 2 de Enns." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let common := #[
    ("isAdult", Value.obj #[("type", .str "boolean"), ("const", .bool true)]),
    ("age", parseClinicalSchema ageValues Age.definition),
    ("shock", parseClinicalSchema shockValues Shock.definition),
    ("comorbidity", parseClinicalSchema comorbidityValues Comorbidity.definition)
  ]
  let preSchema := (NumberRange.fromNats 0 7).schema true
  let completeSchema := (NumberRange.fromNats 0 11).schema true
  let bands : Array RiskBand := #[.low, .intermediate, .high]
  { id := calculatorId
    name := "Escore de Rockall"
    category := "thrombosis-bleeding"
    description := "Prognóstico na hemorragia digestiva alta, com etapas pré-endoscópica e completa explícitas"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Rockall TA, et al. Gut. 1996;38(3):316-321, Table V. DOI: 10.1136/gut.38.3.316",
      "Enns RA, et al. World J Gastroenterol. 2006;12(48):7779-7785, Table 2. DOI: 10.3748/wjg.v12.i48.7779",
      "NICE CG141. Acute upper gastrointestinal bleeding in over 16s, 1.1.1–1.1.2. https://www.nice.org.uk/guidance/cg141/chapter/Recommendations",
      "NICE CG141. Acute upper gastrointestinal bleeding: full guideline, Table 8."
    ]
    inputSchemaJson := .obj #[("oneOf", .arr #[
      Schema.object (common.push ("phase", Schema.stringEnum #["pre-endoscopy"])),
      Schema.object (common ++ #[
        ("phase", Schema.stringEnum #["complete"]),
        ("diagnosis", parseClinicalSchema diagnosisValues Diagnosis.definition),
        ("stigmata", parseClinicalSchema stigmataValues Stigmata.definition)
      ])
    ])]
    resultSchemaJson := .obj #[("oneOf", .arr #[
      SimpleClinicalResult.schema #[
        ("phase", Schema.stringEnum #["pre-endoscopy"]),
        ("preEndoscopyScore", preSchema),
        ("riskBand", Schema.stringEnum #["not-classified"])
      ] preSchema,
      SimpleClinicalResult.schema #[
        ("phase", Schema.stringEnum #["complete"]),
        ("preEndoscopyScore", preSchema),
        ("completeScore", completeSchema),
        ("riskBand", Schema.stringEnum (bands.map RiskBand.key))
      ] completeSchema
    ])]
    evaluate := evaluateJson }

end MedCalc.Calculators.Rockall
