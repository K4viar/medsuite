module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.PediatricEtTube

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "tamanho-de-tot-em-pediatria"
def clinicalVersion := "1.1.1"

private def ageRange := NumberRange.fromNats 2 12

def usesAgeBand (age : JsonNum) : Bool :=
  (ExactRat.ofJsonNum age).le (ExactRat.ofNat 2)

def cuffedDiameter (age : JsonNum) : Float :=
  if usesAgeBand age then 3.5 else age.toFloat / 4 + 3.5

def uncuffedDiameter (age : JsonNum) : Float := age.toFloat / 4 + 4
def oralDepth (age : JsonNum) : Float := age.toFloat / 2 + 12

def sizeInHalfMillimetres (raw : Float) : Nat := (roundFloat (raw * 2)).toUInt64.toNat

def halfMillimetreDiameter (raw : Float) : JsonNum :=
  { mantissa := sizeInHalfMillimetres raw * 5, exp := -1 }

def calculate (age : JsonNum) : SimpleClinicalResult :=
  let rawCuffed := cuffedDiameter age
  let rawUncuffed := uncuffedDiameter age
  let cuffed := halfMillimetreDiameter rawCuffed
  let uncuffed := halfMillimetreDiameter rawUncuffed
  let calculatedCuffed := floatRoundedToJsonNum rawCuffed 2
  let calculatedUncuffed := floatRoundedToJsonNum rawUncuffed 2
  let depth := floatRoundedToJsonNum (oralDepth age) 1
  let ageText := MedCalc.FloatDecimal.formatInputNumber age
  let cuffedBreakdown := if usesAgeBand age then s!"faixa de 1–2 anos = {calculatedCuffed.toString} mm"
    else s!"(idade / 4) + 3,5 = {calculatedCuffed.toString} mm"

  { title := "Estimativa inicial do TOT"
    value := .num cuffed
    unit := some "mm DI, com cuff"
    tone := .info
    metrics := some #[
      { label := "TOT com cuff", value := .num cuffed, unit := some "mm DI" },
      { label := "TOT sem cuff", value := .num uncuffed, unit := some "mm DI" },
      { label := "Profundidade oral inicial", value := .num depth, unit := some "cm nos dentes/gengiva" }
    ]
    breakdown := some #[
      { label := "Sem cuff (Cole)", value := .str s!"(idade / 4) + 4 = {calculatedUncuffed.toString} mm" },
      { label := "Com cuff (ANZCOR)", value := .str cuffedBreakdown },
      { label := "Profundidade oral", value := .str s!"(idade / 2) + 12 = {depth.toString} cm" }
    ]
    interpretation :=
      { severity := .none
        summary := s!"Para {ageText} anos, a estimativa inicial é TOT com cuff de {cuffed.toString} mm de diâmetro interno."
        recommendationLevel := .notApplicable
        recommendations := #[
          s!"Profundidade oral inicial estimada em {depth.toString} cm nos dentes/gengiva; confirme imediatamente e de forma seriada por capnografia, expansão torácica, ausculta e imagem quando indicada.",
          "A AHA 2025 considera razoável preferir tubo com cuff; selecione o tamanho correto e monitore a pressão, habitualmente abaixo de 20–25 cmH₂O."
        ]
        warnings := #[
          { level := .caution
            message := "A referência brasileira SBP 2021 usa faixas de peso/comprimento no lábio. Cruze a estimativa por idade com peso ou fita de comprimento e não trate esses pontos de medição como intercambiáveis." },
          { level := .caution
            message := "Fórmulas por idade não avaliam anatomia nem diferenças de diâmetro externo entre fabricantes. Deixe tubos 0,5 mm menor e maior disponíveis e troque se houver resistência ou vedação inadequada." },
          { level := .caution
            message := "Este modo é limitado a 2–12 anos. Aos 2 anos, o tamanho com cuff vem da faixa etária de 1–2 anos; a fórmula (idade/4) + 3,5 aplica-se somente acima de 2 anos." }
        ] }
    extraFields := #[
      ("uncuffedInternalDiameterMm", .num uncuffed), ("cuffedInternalDiameterMm", .num cuffed),
      ("oralDepthCm", .num depth), ("uncuffedCalculatedDiameterMm", .num calculatedUncuffed),
      ("cuffedCalculatedDiameterMm", .num calculatedCuffed)
    ] }

theorem source_two_year_cutoff (age : JsonNum) :
    usesAgeBand age = true ↔ (ExactRat.ofJsonNum age).leProp (ExactRat.ofNat 2) := by
  simp [usesAgeBand, ExactRat.le_iff_leProp]

theorem fixed_cuffed_size_at_two :
    cuffedDiameter (JsonNum.ofNat 2) = 3.5 := by
  have band : usesAgeBand (JsonNum.ofNat 2) = true := by decide
  simp [cuffedDiameter, band]

theorem cuffed_formula_only_after_two (age : JsonNum)
    (older : ¬ (ExactRat.ofJsonNum age).leProp (ExactRat.ofNat 2)) :
    cuffedDiameter age = age.toFloat / 4 + 3.5 := by
  simp [cuffedDiameter, source_two_year_cutoff, older]

theorem diameter_is_in_half_millimetre_steps (raw : Float) :
    (ExactRat.ofJsonNum (halfMillimetreDiameter raw)).eqVal
      ((ExactRat.ofNat (sizeInHalfMillimetres raw)).divPosNat 2 (by decide)) := by
  simp [halfMillimetreDiameter, ExactRat.ofJsonNum, ExactRat.eqVal, ExactRat.ofNat, ExactRat.divPosNat]
  omega

theorem estimate_always_requires_clinical_confirmation (age : JsonNum) :
    (calculate age).interpretation.recommendationLevel = .notApplicable := by rfl

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "anzcor_two_year_cutoff_formula_after_two_and_fixed_cuffed_size_at_age_two",
      "diameter_in_half_millimetre_steps",
      "initial_estimate_only"
    ]
    unverifiedScope := #[
      "The app uses the ANZCOR age tables from 2 through 12 years, and reports oral depth at teeth or gums. SBP's weight-based lip depth is a separate reference.",
      "Equipment, anatomy, actual position, and pressure require bedside assessment. Approximation and binary64 error bounds are not formally established."
    ] }

def evaluateJson (input : Value) : Value :=
  match ageRange.read input "ageYears" with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe idade entre 2 e 12 anos para estimativa por fórmula."
  | some age => okEnvelope calculatorId clinicalVersion verification (calculate age).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "ANZCOR Guideline 12.2 – Paediatric Advanced Life Support, 2026. Tracheal tube size and insertion depth tables."
        url := "https://www.anzcor.org/home/paediatric-advanced-life-support/guideline-12-2-paediatric-advanced-life-support-pals"
        version := "Guideline 12.2, approved April 2026" },
      { id := "ref-2"
        citation := "AHA/AAP Pediatric Advanced Life Support Guidelines, 2025. DOI: 10.1161/CIR.0000000000001368."
        url := "https://doi.org/10.1161/CIR.0000000000001368"
        version := "2025" },
      { id := "ref-3"
        citation := "Cole F. AMA Am J Dis Child. 1957;94:672–673. DOI: 10.1001/archpedi.1957.04030070084009."
        url := "https://doi.org/10.1001/archpedi.1957.04030070084009"
        version := "1957" },
      { id := "documentation-1"
        citation := "Registro interno MedCalc: Tamanho de TOT em pediatria. Não equivale a conferência independente das fontes citadas."
        url := ""
        version := "Nota interna do repositório (integridade conferida por SHA-256)"
        artifact := some { path := "docs/clinical-references/medcalc/references/tamanho-de-tot-em-pediatria.md", sha256 := "52ea339dde1b0c2c742b00f92096927f4cba08562c36ee9f5821838951e98ada" } }
    ]
    claims := #[
      { id := "age-formulas"
        kind := .formula
        statement := "ANZCOR publica diâmetro sem cuff idade/4+4 mm; com cuff, 3,5 mm entre 1–2 anos e idade/4+3,5 mm após 2 anos; profundidade oral após 1 ano é idade/2+12 cm."
        sources := #[{ sourceId := "ref-1", locator := "§9.5, tabelas For uncuffed tubes, For cuffed tubes e Approx. insertion depth" }]
        declarations := #["MedCalc.Calculators.PediatricEtTube.cuffedDiameter", "MedCalc.Calculators.PediatricEtTube.uncuffedDiameter", "MedCalc.Calculators.PediatricEtTube.oralDepth"]
        theorems := #["MedCalc.Calculators.PediatricEtTube.source_two_year_cutoff", "MedCalc.Calculators.PediatricEtTube.fixed_cuffed_size_at_two", "MedCalc.Calculators.PediatricEtTube.cuffed_formula_only_after_two"]
        support := .sourceVerified
        notes := "Tabelas da página oficial conferidas em 2026-11-21. O marco de profundidade é o centro dos dentes ou gengivas; as três tabelas estão em §9.5. A conferência não valida acurácia individual da estimativa." },
      { id := "app-domain-rounding"
        kind := .domain
        statement := "A interface oferece apenas idades de 2 a 12 anos e arredonda o diâmetro para passos de 0,5 mm."
        sources := #[{ sourceId := "documentation-1", locator := "Implemented formulas and boundary behavior" }]
        declarations := #["MedCalc.Calculators.PediatricEtTube.usesAgeBand", "MedCalc.Calculators.PediatricEtTube.sizeInHalfMillimetres", "MedCalc.Calculators.PediatricEtTube.halfMillimetreDiameter", "MedCalc.Calculators.PediatricEtTube.calculate"]
        theorems := #["MedCalc.Calculators.PediatricEtTube.diameter_is_in_half_millimetre_steps"]
        support := .projectDecision
        notes := "Recorte e apresentação do produto, não limites universais de intubação pediátrica." },
      { id := "confirmation"
        kind := .recommendation
        statement := "Tamanho e profundidade são estimativas; posicionamento exige confirmação clínica e detecção de CO₂ expirado quando aplicável."
        sources := #[{ sourceId := "ref-1", locator := "§9.5, parágrafos após as tabelas e confirmação da posição traqueal" }]
        declarations := #["MedCalc.Calculators.PediatricEtTube.calculate"]
        theorems := #["MedCalc.Calculators.PediatricEtTube.estimate_always_requires_clinical_confirmation"]
        support := .sourceVerified
        notes := "Recomendação e limites da tabela lidos na página oficial em 2026-11-21; não é uma recomendação autônoma de realizar intubação." }
    ]
    publicDocs := #[
      { toolId := some "tamanho-de-tot-em-pediatria"
        method := "Estimativa inicial de diâmetro interno e profundidade oral por idade."
        population := "Crianças 2–12 anos; não é algoritmo para neonato, lactente ou adulto."
        variant := "Cole/ANZCOR; exceção 1–2 anos da tabela ANZCOR; sem conversão entre profundidade labial e dental."
        calculation := "Sem cuff=idade/4+4 mm. Com cuff: aos 2 anos=3,5 mm;>2=idade/4+3,5. Seleção comercial arredonda valor bruto ao 0,5 mm mais próximo. Profundidade oral=idade/2+12 cm."
        thresholds := "Exatamente 2 anos mantém 3,5 mm com cuff. Não há threshold de indicação de intubação."
        interpretation := "Preparar alternativas 0,5 mm menor/maior e confirmar posição com avaliação e CO₂; profundidade é ponto inicial."
        limitations := "Marco é dentes/gengiva, não lábio. Fórmula por idade não substitui peso/comprimento, anatomia, resistência à passagem e protocolo do dispositivo."
        inputs := #[
          { label := "Idade", unit := "anos, aceita fração" }
        ]
        sources := #[
          { id := "anzcor2026"
            reference := .evidence "ref-1" (some "ANZCOR. Guideline 12.2: Paediatric Advanced Life Support. 2026.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-10-02"
            checkNote := "Tabela oficial conferida: cuff 1–2 anos 3,5 mm; acima de 2 idade/4+3,5; sem cuff idade/4+4; profundidade oral idade/2+12 nos dentes/gengiva." }
        ]
        correspondence :=
          { status := "matched"
            summary := "Fórmulas, exceção aos 2 anos e marco de profundidade conferidos na fonte oficial." } }
    ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Tamanho de TOT em pediatria"
    category := "neonatal-pediatrics"
    description := "Estima diâmetros internos e profundidade oral inicial de TOT dos 2 aos 12 anos"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "ANZCOR Guideline 12.2 – Paediatric Advanced Life Support, 2026. Tracheal tube size and insertion depth tables.",
      "AHA/AAP Pediatric Advanced Life Support Guidelines, 2025. DOI: 10.1161/CIR.0000000000001368.",
      "Cole F. AMA Am J Dis Child. 1957;94:672–673. DOI: 10.1001/archpedi.1957.04030070084009."
    ]
    inputSchemaJson := Schema.object #[("ageYears", ageRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("uncuffedInternalDiameterMm", Schema.number), ("cuffedInternalDiameterMm", Schema.number),
      ("oralDepthCm", Schema.number), ("uncuffedCalculatedDiameterMm", Schema.number),
      ("cuffedCalculatedDiameterMm", Schema.number)
    ] (valueSchema := Schema.number)
    evaluate := evaluateJson }

end MedCalc.Calculators.PediatricEtTube
