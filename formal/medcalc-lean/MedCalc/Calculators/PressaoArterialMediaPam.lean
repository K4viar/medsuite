module

public import MedCalc.Json
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.PressaoArterialMediaPam

open MedCalc.Json
open MedCalc.Math
open MedCalc.Types


def calculatorId : String := "pressao-arterial-media-pam"
def clinicalVersion : String := "1.2.0"

def maxSystolicMmHg : ExactRat := ExactRat.ofNat 400
def maxDiastolicMmHg : ExactRat := ExactRat.ofNat 300
def contextualThresholdMmHg : ExactRat := ExactRat.ofNat 65

structure PamInput where
  systolic : ExactRat
  diastolic : ExactRat

def isValidDomain (sbp dbp : ExactRat) : Bool :=
  sbp.gt (ExactRat.ofNat 0) &&
  sbp.le maxSystolicMmHg &&
  dbp.gt (ExactRat.ofNat 0) &&
  dbp.le maxDiastolicMmHg &&
  sbp.gt dbp

def validateInput (sbp dbp : ExactRat) : Option PamInput :=
  if isValidDomain sbp dbp then some { systolic := sbp, diastolic := dbp } else none

def rawMap (sbp dbp : ExactRat) : ExactRat :=
  (sbp.add (dbp.mul (ExactRat.ofNat 2))).divPosNat 3 (by decide)

def rawMapFromPulsePressure (sbp dbp : ExactRat) : ExactRat :=
  dbp.add ((sbp.sub dbp).divPosNat 3 (by decide))

def pulsePressure (sbp dbp : ExactRat) : ExactRat :=
  sbp.sub dbp

def isBelowContextual65 (sbp dbp : ExactRat) : Bool :=
  (rawMap sbp dbp).lt contextualThresholdMmHg

def displayMapNum (sbp dbp : ExactRat) : JsonNum :=
  (rawMap sbp dbp).roundToJsonNum 0

def mapBeforeDisplayRoundingNum (sbp dbp : ExactRat) : JsonNum :=
  (rawMap sbp dbp).roundToJsonNum 1

def pulsePressureDisplayNum (sbp dbp : ExactRat) : JsonNum :=
  (pulsePressure sbp dbp).roundToJsonNum 0

def calculate (input : PamInput) : SimpleClinicalResult :=
  let mapNum := displayMapNum input.systolic input.diastolic
  let map1Num := mapBeforeDisplayRoundingNum input.systolic input.diastolic
  let ppNum := pulsePressureDisplayNum input.systolic input.diastolic
  let below65 := isBelowContextual65 input.systolic input.diastolic
  let summary :=
    if below65 then
      "PAM estimada: " ++ mapNum.toString ++ " mmHg (" ++ map1Num.toString ++ " mmHg antes do arredondamento; abaixo do alvo contextual de 65 mmHg)."
    else
      "PAM estimada: " ++ mapNum.toString ++ " mmHg."
  { title := "PAM estimada"
  , value := .num mapNum
  , unit := some "mmHg"
  , tone := if below65 then .warning else .info
  , metrics := some #[
      { label := "Antes do arredondamento de tela", value := .num map1Num, unit := some "mmHg" },
      { label := "Pressão de pulso", value := .num ppNum, unit := some "mmHg" }
    ]
  , interpretation :=
      { severity := if below65 then .moderate else .none
      , summary := summary
      , recommendationLevel := .notApplicable
      , recommendations := #[
          "Confirme a técnica de aferição e interprete a pressão junto com perfusão, pressão basal, comorbidades e trajetória clínica."
        ]
      , warnings := #[
          { level := .info
          , message := "Esta é uma aproximação para frequência cardíaca e onda de pulso usuais. Ela não substitui a PAM medida pelo monitor oscilométrico nem a média integrada da onda arterial." },
          { level := .caution
          , message := "No choque séptico, a SSC de 2026 recomenda alvo inicial de 65 mmHg, não um limite universal. A partir dos 65 anos, sugere uma faixa inicial de 60–65 mmHg. A ESICM de 2025 admite alvos maiores em contextos como hipertensão crônica responsiva e trauma cranioencefálico grave." }
        ]
      }
  , extraFields := #[
      ("mapMmHg", .num mapNum),
      ("mapBeforeDisplayRoundingMmHg", .num map1Num),
      ("isBelowContextual65MmHg", .bool below65),
      ("pulsePressureMmHg", .num ppNum)
    ]
  }

def parseInput (json : Value) : Option PamInput := do
  let sbpNum ← json.getNum? "systolicBpMmHg"
  let dbpNum ← json.getNum? "diastolicBpMmHg"
  validateInput (ExactRat.ofJsonNum sbpNum) (ExactRat.ofJsonNum dbpNum)

def verification : VerificationReport :=
  { status := .partiallyVerified
  , provenProperties := #[
      "formula_equivalence_sbp_plus_2dbp_div_3_and_dbp_plus_pp_div_3",
      "physiological_bounds_dbp_lt_rawMap_lt_sbp",
      "pulse_pressure_strictly_positive_when_dbp_lt_sbp",
      "exact_unrounded_threshold_lt_65_iff_sbp_plus_2dbp_lt_195",
      "boundary_94_50_displays_65_while_remaining_below_65",
      "boundary_95_50_exact_threshold_not_below_65",
      "boundary_96_50_above_threshold_displays_65_and_65_3",
      "strict_monotonicity_in_systolic_and_diastolic",
      "rejects_systolic_le_diastolic"
    ]
  , unverifiedScope := #[
      "Numeric range guardrails (SBP 1–400, DBP 1–300) and JSON parsing are checked empirically rather than proven universally.",
      "Hemodynamic validity of the indirect 1/3 formula under abnormal heart rate or arterial waveform.",
      "Portuguese clinical phrasing and ESICM/SSC/HU-UFSC prose require human clinical review."
    ]
  }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none =>
    errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe pressão sistólica maior que diastólica, em mmHg."
  | some input =>
    okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def inputSchemaJson : Value :=
  .obj #[
    ("type", .str "object"),
    ("required", .arr #[.str "systolicBpMmHg", .str "diastolicBpMmHg"]),
    ("properties", .obj #[
      ("systolicBpMmHg", .obj #[
        ("type", .str "number"),
        ("exclusiveMinimum", Value.ofNat 0),
        ("maximum", Value.ofNat 400),
        ("description", .str "Pressão arterial sistólica em mmHg (deve ser maior que a diastólica)")
      ]),
      ("diastolicBpMmHg", .obj #[
        ("type", .str "number"),
        ("exclusiveMinimum", Value.ofNat 0),
        ("maximum", Value.ofNat 300),
        ("description", .str "Pressão arterial diastólica em mmHg")
      ])
    ])
  ]

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ssc-2026"
        citation := "Surviving Sepsis Campaign. International Guidelines for Management of Sepsis and Septic Shock 2026. SCCM/ESICM."
        url := "https://www.sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-campaign-international-guidelines-for-management-of-sepsis-and-septic-shock-2026"
        version := "Surviving Sepsis Campaign, 2026" },
      { id := "ref-1"
        citation := "Muntner P, et al. Measurement of Blood Pressure in Humans. Hypertension. 2019;73:e35-e66."
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC11409525/"
        version := "2019" },
      { id := "ref-2"
        citation := "Razminia M, et al. Catheter Cardiovasc Interv. 2004;63:419-425."
        url := "https://pubmed.ncbi.nlm.nih.gov/15558774/"
        version := "2004" },
      { id := "ref-3"
        citation := "HU-UFSC/Ebserh. Protocolo de Sepse Adulto PS.PRT.COSEP.0002/24 (2024)."
        url := "https://www.gov.br/ebserh-intensifica-assistencia-a-distancia-como-estrategia-de-combate-a-covid-19/pt-br/hospitais-universitarios/regiao-sul/hu-ufsc/governanca/colegiados-internos/comite-de-seguranca-do-paciente-cosep/sepse/protocolo-de-sepse-adulto.pdf/%40%40download/file"
        version := "2024" },
      { id := "ref-4"
        citation := "Evans L, et al. Surviving Sepsis Campaign Guidelines 2021."
        url := "https://www.sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-guidelines-2021"
        version := "2021" },
      { id := "ref-5"
        citation := "Monnet X, et al. ESICM guidelines on circulatory shock and hemodynamic monitoring 2025."
        url := "https://doi.org/10.1007/s00134-025-08137-z"
        version := "2025" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Pressão arterial média. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/pressao-arterial-media-pam.md", sha256 := "21d4d7c70705f30d47c0bddd7114bc2b13e270592ae491eed736778b046fc149" } }
    ]
    claims := #[
      { id := "map-approximation"
        kind := .formula
        statement := "A PAM aproximada é PAD + (PAS−PAD)/3, equivalente a (PAS+2×PAD)/3; a aproximação não é a integral da pressão arterial invasiva."
        sources := #[{ sourceId := "ref-1", locator := "Blood pressure components, definição da PAM com frequência cardíaca normal" }]
        declarations := #["MedCalc.Calculators.PressaoArterialMediaPam.rawMap", "MedCalc.Calculators.PressaoArterialMediaPam.rawMapFromPulsePressure", "MedCalc.Calculators.PressaoArterialMediaPam.pulsePressure"]
        theorems := #["MedCalc.Calculators.PressaoArterialMediaPam.formula_equivalent", "MedCalc.Calculators.PressaoArterialMediaPam.dbp_lt_rawMap", "MedCalc.Calculators.PressaoArterialMediaPam.rawMap_lt_sbp", "MedCalc.Calculators.PressaoArterialMediaPam.pulsePressure_pos"]
        support := .sourceVerified
        notes := "A declaração da AHA apresenta as duas expressões equivalentes. O peso de um terço é uma aproximação para frequência usual." },
      { id := "input-and-display"
        kind := .domain
        statement := "PAS deve exceder PAD; os máximos de 400/300 mmHg e o arredondamento são guardas operacionais. O corte contextual é avaliado antes do arredondamento."
        sources := #[{ sourceId := "documentation-1", locator := "Validação de entradas" }]
        declarations := #["MedCalc.Calculators.PressaoArterialMediaPam.isValidDomain", "MedCalc.Calculators.PressaoArterialMediaPam.validateInput", "MedCalc.Calculators.PressaoArterialMediaPam.displayMapNum", "MedCalc.Calculators.PressaoArterialMediaPam.isBelowContextual65"]
        theorems := #["MedCalc.Calculators.PressaoArterialMediaPam.rejects_sbp_le_dbp", "MedCalc.Calculators.PressaoArterialMediaPam.below65_iff_linear"]
        support := .projectDecision
        notes := "Não converter limites de entrada em faixas fisiológicas normais." },
      { id := "contextual-65"
        kind := .recommendation
        statement := "O limite exibido de 65 mmHg é a referência geral inicial da SSC 2026 no choque séptico. Aos 65 anos ou mais a diretriz sugere iniciar entre 60 e 65 mmHg."
        sources := #[{ sourceId := "ssc-2026", locator := "SSC 2026, Initial resuscitation: alvo geral inicial e recomendação condicional de 60–65 mmHg a partir de 65 anos" }, { sourceId := "ref-4", locator := "SSC 2021, recomendação 9, Mean arterial pressure" }]
        declarations := #["MedCalc.Calculators.PressaoArterialMediaPam.contextualThresholdMmHg", "MedCalc.Calculators.PressaoArterialMediaPam.calculate"]
        theorems := #["MedCalc.Calculators.PressaoArterialMediaPam.below65_iff_linear"]
        support := .sourceVerified
        notes := "A SSC 2026 mantém 65 mmHg como alvo geral inicial e sugere faixa inicial de 60–65 mmHg para adultos com choque séptico com 65 anos ou mais. O aplicativo não recolhe idade e exibe o limite numérico contextual. A prova refere-se à comparação exata da PAM calculada com 65 mmHg." }
    ]
    publicDocs := #[
      { method := "Aproximação indireta da PAM a partir de PAS e PAD."
        population := "Leitura hemodinâmica contextual a partir de uma aferição válida de pressão."
        variant := "Fórmula tradicional 1/3–2/3, sem correção por FC de Razminia."
        calculation := "PAM = (PAS + 2 × PAD)/3; pressão de pulso = PAS − PAD. O valor principal é arredondado ao inteiro, com uma casa decimal adicional. A comparação com 65 usa o valor matemático não arredondado."
        thresholds := "<65 mmHg recebe atenção contextual; ≥65 não é declarado normal ou seguro."
        interpretation := "A SSC 2026 recomenda alvo geral inicial de 65 mmHg no choque séptico e sugere 60–65 mmHg para pacientes com 65 anos ou mais. Interpretar a PAM com a perfusão, a pressão basal e a trajetória clínica."
        limitations := "Não substitui PAM oscilométrica ou média integrada arterial. FC e forma de onda alteram a aproximação; 65 mmHg não é limite universal."
        inputs := #[
          { label := "PAS e PAD", unit := "mmHg", notes := some "Positivas; PAS >PAD; máximos 400/300 são travas de entrada" }
        ]
        sources := #[
          { id := "ssc2026"
            reference := .evidence "ssc-2026" (some "SCCM/ESICM. Surviving Sepsis Campaign 2026.") none
            role := "context"
            supports := #["thresholds", "interpretation"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Recomendações de alvo geral inicial e faixa de 60–65 mmHg em adultos a partir de 65 anos com choque séptico." },
          { id := "razminia2004"
            reference := .publicContext "Razminia M, et al. Catheter Cardiovasc Interv. 2004;63:419–425." (some "https://onlinelibrary.wiley.com/doi/10.1002/ccd.20217")
            role := "definition"
            supports := #["method", "population", "calculation", "thresholds", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-10-02"
            checkNote := "Resumo primário no editor conferido: fórmula tradicional pondera 1/3PAS+2/3PAD; descreve limitação com FC e compara fórmula nova. Não implica que o app implementa a fórmula nova." }
        ]
        correspondence :=
          { status := "partial"
            summary := "Leitura direta do código; comparação externa limitada aos trechos e tabelas explicitamente descritos nas fontes." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
  , name := "Pressão arterial média"
  , category := "cardiovascular"
  , description := "Estimativa indireta da PAM a partir da sistólica e diastólica, com limitações e contexto hemodinâmico"
  , clinicalVersion := clinicalVersion
  , verification := verification
  , references := #[
      "Surviving Sepsis Campaign. International Guidelines for Management of Sepsis and Septic Shock 2026. SCCM/ESICM.",
      "Muntner P, et al. Measurement of Blood Pressure in Humans. Hypertension. 2019;73:e35-e66.",
      "Razminia M, et al. Catheter Cardiovasc Interv. 2004;63:419-425.",
      "HU-UFSC/Ebserh. Protocolo de Sepse Adulto PS.PRT.COSEP.0002/24 (2024).",
      "Evans L, et al. Surviving Sepsis Campaign Guidelines 2021.",
      "Monnet X, et al. ESICM guidelines on circulatory shock and hemodynamic monitoring 2025."
    ]
  , inputSchemaJson := inputSchemaJson
  , resultSchemaJson := SimpleClinicalResult.schema #[
     ("mapMmHg", Schema.number),
     ("mapBeforeDisplayRoundingMmHg", Schema.number),
     ("isBelowContextual65MmHg", Schema.boolean),
     ("pulsePressureMmHg", Schema.number)
    ]
  , evaluate := evaluateJson
  }


theorem formula_equivalent (sbp dbp : ExactRat) :
    (rawMap sbp dbp).eqVal (rawMapFromPulsePressure sbp dbp) := by
  unfold ExactRat.eqVal rawMap rawMapFromPulsePressure ExactRat.add ExactRat.sub ExactRat.mul ExactRat.divPosNat ExactRat.ofNat
  simp only [Int.ofNat_eq_natCast, Int.natCast_mul]
  grind

theorem dbp_lt_rawMap (sbp dbp : ExactRat) (h : dbp.ltProp sbp) :
    dbp.ltProp (rawMap sbp dbp) := by
  unfold ExactRat.ltProp at h ⊢
  unfold rawMap ExactRat.add ExactRat.mul ExactRat.divPosNat ExactRat.ofNat
  simp only [Int.ofNat_eq_natCast, Int.natCast_mul]
  have hd : (0 : Int) < (dbp.den : Int) := Int.natCast_pos.mpr dbp.denPos
  have hmul : dbp.num * (sbp.den : Int) * (dbp.den : Int) < sbp.num * (dbp.den : Int) * (dbp.den : Int) :=
    Int.mul_lt_mul_of_pos_right h hd
  grind

theorem rawMap_lt_sbp (sbp dbp : ExactRat) (h : dbp.ltProp sbp) :
    (rawMap sbp dbp).ltProp sbp := by
  unfold ExactRat.ltProp at h ⊢
  unfold rawMap ExactRat.add ExactRat.mul ExactRat.divPosNat ExactRat.ofNat
  simp only [Int.ofNat_eq_natCast, Int.natCast_mul]
  have hs : (0 : Int) < (sbp.den : Int) := Int.natCast_pos.mpr sbp.denPos
  have hmul : dbp.num * (sbp.den : Int) * (sbp.den : Int) < sbp.num * (dbp.den : Int) * (sbp.den : Int) :=
    Int.mul_lt_mul_of_pos_right h hs
  grind

theorem pulsePressure_pos (sbp dbp : ExactRat) (h : dbp.ltProp sbp) :
    (ExactRat.ofNat 0).ltProp (pulsePressure sbp dbp) := by
  unfold ExactRat.ltProp at h ⊢
  unfold pulsePressure ExactRat.sub ExactRat.ofNat
  simp only [Int.ofNat_eq_natCast, Int.natCast_mul]
  omega

theorem below65_iff_linear (sbp dbp : ExactRat) :
    isBelowContextual65 sbp dbp = true ↔
      (sbp.add (dbp.mul (ExactRat.ofNat 2))).ltProp (ExactRat.ofNat 195) := by
  unfold isBelowContextual65 rawMap contextualThresholdMmHg ExactRat.lt ExactRat.ltProp
    ExactRat.add ExactRat.mul ExactRat.divPosNat ExactRat.ofNat
  simp only [decide_eq_true_eq, Int.ofNat_eq_natCast, Int.natCast_mul]
  omega

theorem boundary_94_50 :
    displayMapNum (ExactRat.ofNat 94) (ExactRat.ofNat 50) = JsonNum.ofNat 65 ∧
    mapBeforeDisplayRoundingNum (ExactRat.ofNat 94) (ExactRat.ofNat 50) = JsonNum.ofScaled 647 1 ∧
    isBelowContextual65 (ExactRat.ofNat 94) (ExactRat.ofNat 50) = true := by
  decide

theorem boundary_95_50 :
    displayMapNum (ExactRat.ofNat 95) (ExactRat.ofNat 50) = JsonNum.ofNat 65 ∧
    mapBeforeDisplayRoundingNum (ExactRat.ofNat 95) (ExactRat.ofNat 50) = JsonNum.ofNat 65 ∧
    isBelowContextual65 (ExactRat.ofNat 95) (ExactRat.ofNat 50) = false := by
  decide

theorem boundary_96_50 :
    displayMapNum (ExactRat.ofNat 96) (ExactRat.ofNat 50) = JsonNum.ofNat 65 ∧
    mapBeforeDisplayRoundingNum (ExactRat.ofNat 96) (ExactRat.ofNat 50) = JsonNum.ofScaled 653 1 ∧
    isBelowContextual65 (ExactRat.ofNat 96) (ExactRat.ofNat 50) = false := by
  decide

theorem monotone_sbp (s1 s2 dbp : ExactRat) (h : s1.ltProp s2) :
    (rawMap s1 dbp).ltProp (rawMap s2 dbp) := by
  unfold ExactRat.ltProp at h ⊢
  unfold rawMap ExactRat.add ExactRat.mul ExactRat.divPosNat ExactRat.ofNat
  simp only [Int.ofNat_eq_natCast, Int.natCast_mul]
  have hd : (0 : Int) < (dbp.den : Int) := Int.natCast_pos.mpr dbp.denPos
  have h1 : s1.num * (s2.den : Int) * (dbp.den : Int) < s2.num * (s1.den : Int) * (dbp.den : Int) :=
    Int.mul_lt_mul_of_pos_right h hd
  have h2 : s1.num * (s2.den : Int) * (dbp.den : Int) * (dbp.den : Int) <
      s2.num * (s1.den : Int) * (dbp.den : Int) * (dbp.den : Int) :=
    Int.mul_lt_mul_of_pos_right h1 hd
  grind

theorem monotone_dbp (sbp d1 d2 : ExactRat) (h : d1.ltProp d2) :
    (rawMap sbp d1).ltProp (rawMap sbp d2) := by
  unfold ExactRat.ltProp at h ⊢
  unfold rawMap ExactRat.add ExactRat.mul ExactRat.divPosNat ExactRat.ofNat
  simp only [Int.ofNat_eq_natCast, Int.natCast_mul]
  have hs : (0 : Int) < (sbp.den : Int) := Int.natCast_pos.mpr sbp.denPos
  have h1 : d1.num * (d2.den : Int) * (sbp.den : Int) < d2.num * (d1.den : Int) * (sbp.den : Int) :=
    Int.mul_lt_mul_of_pos_right h hs
  have h2 : d1.num * (d2.den : Int) * (sbp.den : Int) * (sbp.den : Int) <
      d2.num * (d1.den : Int) * (sbp.den : Int) * (sbp.den : Int) :=
    Int.mul_lt_mul_of_pos_right h1 hs
  grind

theorem rejects_sbp_le_dbp (sbp dbp : ExactRat) (h : sbp.leProp dbp) :
    isValidDomain sbp dbp = false := by
  unfold isValidDomain ExactRat.gt ExactRat.lt
  unfold ExactRat.leProp at h
  have hnot : ¬ (dbp.num * (sbp.den : Int) < sbp.num * (dbp.den : Int)) := by omega
  simp [hnot]

end MedCalc.Calculators.PressaoArterialMediaPam
