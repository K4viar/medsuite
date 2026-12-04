module

public import MedCalc.Types
public import MedCalc.Math

public section

namespace MedCalc.Calculators.Fisher

open MedCalc.Json MedCalc.Types MedCalc.Math

def calculatorId := "fisher-hemorragia-subaracnoide"
def clinicalVersion := "1.1.0"

inductive Grade where
  | noVisibleBlood | thinOrDiffuse | localizedClotOrThick | intraparenchymalOrVentricular
  deriving DecidableEq

def Grade.number : Grade → Nat
  | .noVisibleBlood => 1
  | .thinOrDiffuse => 2
  | .localizedClotOrThick => 3
  | .intraparenchymalOrVentricular => 4

def Grade.code : Grade → String
  | .noVisibleBlood => "1"
  | .thinOrDiffuse => "2"
  | .localizedClotOrThick => "3"
  | .intraparenchymalOrVentricular => "4"

def grades : Array Grade :=
  #[.noVisibleBlood, .thinOrDiffuse, .localizedClotOrThick, .intraparenchymalOrVentricular]

def parseGrade (code : String) : Option Grade :=
  grades.find? (·.code == code)

def calculate (grade : Grade) : SimpleClinicalResult :=
  let (summary, severity, tone) : String × Severity × Tone := match grade with
    | .noVisibleBlood => ("Sem sangue subaracnoideo visível na TC.", .low, .info)
    | .thinOrDiffuse =>
      ("Deposição difusa de sangue subaracnoideo ou camada vertical fina, sem coágulo localizado.", .low, .info)
    | .localizedClotOrThick =>
      ("Coágulo localizado ou camada vertical de sangue subaracnoideo com espessura >= 1 mm.", .high, .danger)
    | .intraparenchymalOrVentricular =>
      ("Sangue intracerebral ou intraventricular com sangue subaracnoideo fino/difuso ou ausente, sem coágulo cisternal espesso.", .moderate, .warning)
  let warnings : Array ClinicalWarning := #[
    { level := .danger
      message := "Fisher clássico descreve o padrão de sangue na TC e estima risco histórico de vasoespasmo; não é diagnóstico, prognóstico individual nem decisão terapêutica isolada." },
    { level := .info
      message := "Este resultado descreve o Fisher clássico, não a escala Fisher modificada. Na escala clássica, HSA espessa/coágulo cisternal permanece grau 3 mesmo com sangue intraventricular." }
  ]
  let warnings :=
    if grade = .noVisibleBlood then
      warnings.push {
        level := .danger
        message := "Fisher 1 significa apenas ausência de sangue visível nesta TC; não exclui HSA quando a suspeita clínica persiste e não interrompe a investigação indicada."
      }
    else warnings
  { title := "Fisher clássico"
    value := .num (JsonNum.ofNat grade.number)
    tone := tone
    metrics := some #[{ label := "Grau Fisher", value := .str ("Fisher " ++ toString grade.number) }]
    interpretation :=
      { severity := severity
        summary := summary
        recommendationLevel := .urgent
        recommendations := #[
          "Diante de suspeita clínica ou HSA confirmada, mantenha avaliação neurovascular/neurocirúrgica urgente; não use o grau para adiar diagnóstico, monitorização ou tratamento."
        ]
        warnings := warnings }
    extraFields := #[("grade", Value.ofNat grade.number)] }

theorem source_grade_mapping :
    Grade.noVisibleBlood.number = 1 ∧ Grade.thinOrDiffuse.number = 2 ∧
    Grade.localizedClotOrThick.number = 3 ∧ Grade.intraparenchymalOrVentricular.number = 4 := by decide

theorem parse_grade_code (g : Grade) : parseGrade g.code = some g := by
  cases g <;> decide

theorem all_grades_keep_urgent_context (g : Grade) :
    (calculate g).interpretation.recommendationLevel = .urgent := by
  cases g <;> rfl

inductive SubarachnoidBlood where
  | absent | thin | thick
  deriving DecidableEq

def modifiedGrade : SubarachnoidBlood → Bool → Nat
  | .absent, false => 0
  | .thin, false => 1
  | .absent, true | .thin, true => 2
  | .thick, false => 3
  | .thick, true => 4

theorem modified_grade_matrix :
    modifiedGrade .absent false = 0 ∧ modifiedGrade .thin false = 1 ∧
    modifiedGrade .absent true = 2 ∧ modifiedGrade .thin true = 2 ∧
    modifiedGrade .thick false = 3 ∧ modifiedGrade .thick true = 4 := by decide

theorem ventricular_blood_raises_modified_grade (blood : SubarachnoidBlood) :
    modifiedGrade blood false < modifiedGrade blood true := by cases blood <;> decide

def calculateModified (blood : SubarachnoidBlood) (ivh : Bool) : SimpleClinicalResult :=
  let grade := modifiedGrade blood ivh
  let pattern := match blood with
    | .absent => "Sem sangue subaracnoideo visível"
    | .thin => "HSA fina, focal ou difusa"
    | .thick => "HSA espessa, focal ou difusa"
  { title := "Fisher modificado"
    value := .num (JsonNum.ofNat grade)
    tone := .info
    interpretation := {
      severity := .none
      summary := pattern ++ (if ivh then ", com hemorragia intraventricular." else ", sem hemorragia intraventricular.")
      recommendationLevel := .urgent
      recommendations := #["Avalie a suspeita de HSA com urgência, inclusive quando a TC inicial não mostra sangue."]
      warnings := #[{level := .info, message := "A classificação descreve o padrão da TC de admissão e sua associação com vasoespasmo sintomático. O grau isolado não determina tratamento nem probabilidade individual."}] }
    extraFields := #[("mode", .str "modified"), ("grade", Value.ofNat grade)] }

private def parseModified (input : Value) : Option SimpleClinicalResult := do
  let blood ← (← input.getStr? "bloodPattern") |> fun
    | "absent" => some SubarachnoidBlood.absent
    | "thin" => some .thin
    | "thick" => some .thick
    | _ => none
  let ivh ← (← input.getStr? "ivh") |> fun
    | "present" => some true
    | "absent" => some false
    | _ => none
  return calculateModified blood ivh

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #["classical_ct_pattern_to_grade_mapping", "all_grade_codes_round_trip", "modified_fisher_matrix_including_isolated_ivh", "ivh_strictly_increases_modified_grade", "urgent_context_including_grade_one"]
    unverifiedScope := #[
      "Selection of the CT pattern, including borderline thickness and mixed findings, requires clinical judgment.",
      "The Portuguese wording and the grading scale's prognostic performance are outside the formal proofs."
    ] }

def evaluateJson (input : Value) : Value :=
  let result := match input.getField? "mode" with
    | some (.str "modified") => parseModified input
    | none | some (.str "classic") => ((input.getStr? "grade").bind parseGrade).map calculate
    | _ => none
  match result with
  | some value => okEnvelope calculatorId clinicalVersion verification value.toJson
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe o grau clássico ou, no modo modificado, o padrão da HSA e a presença ou ausência de sangue intraventricular."

def evidence : ScientificEvidence := {
  sources := #[
    { id := "fisher"
      citation := "https://pubmed.ncbi.nlm.nih.gov/7354892/"
      url := "https://pubmed.ncbi.nlm.nih.gov/7354892/"
      version := "Fisher, Kistler e Davis, Neurosurgery 6 (1980), pp. 1–9, DOI 10.1227/00006123-198001000-00001." },
    { id := "frontera"
      citation := "https://doi.org/10.1227/01.NEU.0000243277.86222.6C"
      url := "https://doi.org/10.1227/01.NEU.0000243277.86222.6C"
      version := "Frontera et al., Neurosurgery 59 (2006), pp. 21–27, Tabelas 1–2." },
    { id := "aha"
      citation := "https://doi.org/10.1161/STR.0000000000000436"
      url := "https://doi.org/10.1161/STR.0000000000000436"
      version := "Hoh et al., AHA/ASA, Stroke 54 (2023), e314–e370." }
  ]
  claims := #[
    { id := "classico"
      kind := .classification
      statement := "No Fisher clássico, grau I corresponde à ausência de sangue detectado, II a sangue difuso/fino, III a coágulo localizado ou camada vertical ≥1 mm, e IV a sangue intraventricular/intracerebral com HSA fina/difusa ou ausente."
      sources := #[{ sourceId := "fisher", locator := "Resumo: camada de sangue de 1 mm ou mais em fissuras/cisternas verticais, material e resultados dos grupos 1–4" }, { sourceId := "frontera", locator := "Métodos, p. 22; Tabela 1, colunas SAH classification, IVH e Fisher grade, especialmente HSA espessa com IVH" }]
      declarations := #["MedCalc.Calculators.Fisher.Grade.number", "MedCalc.Calculators.Fisher.grades", "MedCalc.Calculators.Fisher.calculate"]
      theorems := #["MedCalc.Calculators.Fisher.source_grade_mapping", "MedCalc.Calculators.Fisher.parse_grade_code"]
      support := .sourceVerified
      notes := "O resumo original inclui exatamente 1 mm. A espessura é da camada vertical. A coluna clássica da Tabela 1 de Frontera confirma grau III para HSA espessa mesmo com sangue intraventricular. A seleção do padrão clássico é clínica." },
    { id := "modificado"
      kind := .classification
      statement := "Na tabela modificada, sem HSA ou sangue ventricular = 0, HSA fina isolada = 1, sangue ventricular com HSA fina ou ausente = 2, HSA espessa isolada = 3 e HSA espessa com sangue ventricular = 4."
      sources := #[{ sourceId := "frontera", locator := "p. 22, Tabela 1, todas as linhas, inclusive No SAH / Present; Métodos, CT Analysis; p. 23, Figura 1 e Tabela 2" }]
      declarations := #["MedCalc.Calculators.Fisher.modifiedGrade", "MedCalc.Calculators.Fisher.calculateModified", "MedCalc.Calculators.Fisher.evaluateJson"]
      theorems := #["MedCalc.Calculators.Fisher.modified_grade_matrix", "MedCalc.Calculators.Fisher.ventricular_blood_raises_modified_grade"]
      support := .sourceVerified
      notes := "Os cinco graus foram conferidos diretamente na matriz do artigo original, que inclui hemorragia intraventricular isolada no grau 2. Na coorte, a leitura da HSA como fina ou espessa foi qualitativa. A regra de 1 mm da edição clássica não foi transportada para o modo modificado." },
    { id := "urgencia"
      kind := .recommendation
      statement := "Suspeita de HSA requer investigação urgente. Um padrão com pouco sangue ou exame inicialmente negativo não encerra a avaliação."
      sources := #[{ sourceId := "aha", locator := "Seções 4.1 (presenting symptoms, diagnóstico em caso de TC negativa conforme apresentação) e 4.2 (sistemas de cuidado)" }]
      declarations := #["MedCalc.Calculators.Fisher.calculate", "MedCalc.Calculators.Fisher.calculateModified"]
      theorems := #["MedCalc.Calculators.Fisher.all_grades_keep_urgent_context"]
      support := .sourceVerified
      notes := "O aplicativo mantém a urgência em ambos os modos e apresenta o grau como achado da tomografia. Os estudos de associação com vasoespasmo não estabelecem prognóstico individual ou conduta por grau." }
  ]
  publicDocs := #[
    { method := "Descrição tomográfica por Fisher clássico ou pela matriz modificada de Frontera."
      population := "Suspeita ou confirmação de hemorragia subaracnoide; derivação em aneurisma roto."
      variant := "Fisher clássico de 1980 e Fisher modificado de Frontera de 2006. A classificação de HSA fina/espessa em Frontera é qualitativa."
      calculation := "O modo clássico informa o grau correspondente ao padrão escolhido. O modo modificado cruza a HSA na TC com a presença de hemorragia ventricular."
      thresholds := "1 sem sangue; 2 sangue difuso/camada <1 mm; 3 coágulo/camada ≥1 mm; 4 sangue intraparenquimatoso/intraventricular com HSA fina ou ausente. Modificado: 0 sem sangue; 1 HSA fina isolada; 2 sangue ventricular com HSA fina ou ausente; 3 HSA espessa isolada; 4 HSA espessa com sangue ventricular."
      interpretation := "Associação histórica com vasoespasmo, não ordem monotônica de prognóstico individual."
      limitations := "TC inicial negativa não encerra investigação quando há suspeita. Grau não define terapia, alta ou urgência; requer avaliação neurovascular."
      inputs := #[
        { label := "Padrão de TC", unit := "grau clássico 1–4, ou HSA ausente/fina/espessa e sangue ventricular presente/ausente" }
      ]
      sources := #[
        { id := "fisher1980"
          reference := .evidence "fisher" (some "Fisher CM, Kistler JP, Davis JM. Relation of cerebral vasospasm to subarachnoid hemorrhage visualized by CT. Neurosurgery. 1980;6:1–9. DOI: 10.1227/00006123-198001000-00001.") none
          role := "definition"
          supports := #["method", "population", "limitations", "variant"]
          checkStatus := "abstract-checked"
          checkedOn := "2026-11-21"
          checkNote := "O resumo original inclui camadas verticais de exatamente 1 mm. Conferidos os grupos de distribuição e a associação original com vasoespasmo." },
        { id := "frontera2006"
          reference := .evidence "frontera" (some "Frontera et al. Prediction of symptomatic vasospasm after subarachnoid hemorrhage: the modified Fisher scale. Neurosurgery 2006;59:21–27.") none
          role := "definition"
          supports := #["method", "inputs", "calculation", "thresholds", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Tabela 1, p. 22: hemorragia intraventricular isolada corresponde ao grau 2. HSA espessa com sangue ventricular equivale a grau III clássico e 4 modificado." }
      ]
      correspondence :=
        { status := "matched"
          summary := "Conferidos o limite inclusivo de 1 mm no original e as combinações de HSA e hemorragia ventricular na Tabela 1 de Frontera." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Escala de Fisher"
    category := "neurology-stroke-coma"
    description := "Fisher clássico e modificado para hemorragia subaracnoidea na TC"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "https://pubmed.ncbi.nlm.nih.gov/7354892/",
      "https://doi.org/10.1227/01.NEU.0000243277.86222.6C",
      "https://doi.org/10.1161/STR.0000000000000436"
    ]
    inputSchemaJson := .obj #[("oneOf", .arr #[
      .obj #[("type", .str "object"), ("required", .arr #[.str "grade"]),
        ("properties", .obj #[("mode", .obj #[("const", .str "classic")]),
          ("grade", Schema.stringEnum (grades.map Grade.code))])],
      Schema.object #[("mode", .obj #[("const", .str "modified")]),
        ("bloodPattern", Schema.stringEnum #["absent", "thin", "thick"]),
        ("ivh", Schema.stringEnum #["absent", "present"]) ]])]
    resultSchemaJson := .obj #[("oneOf", .arr #[
      .obj #[("allOf", .arr #[SimpleClinicalResult.schema #[("grade", (NumberRange.fromNats 1 4).schema true)],
        .obj #[("not", .obj #[("required", .arr #[.str "mode"])])]])],
      SimpleClinicalResult.schema #[("mode", .obj #[("const", .str "modified")]),
        ("grade", (NumberRange.fromNats 0 4).schema true)] ])]
    evaluate := evaluateJson }

end MedCalc.Calculators.Fisher
