module

public import MedCalc.FloatDecimal
public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.Testosterone

open MedCalc.Json MedCalc.Math MedCalc.FloatDecimal MedCalc.Types

def calculatorId := "testosterona-livre-e-biodisponivel"
def clinicalVersion := "1.2.0"

private def totalRange : NumberRange := ⟨JsonNum.ofScaled 1 1, JsonNum.ofNat 200⟩
private def shbgRange := NumberRange.fromNats 1 300
private def albuminRange := NumberRange.fromNats 1 7

structure Input where
  total : JsonNum
  shbg : JsonNum
  albumin : JsonNum

def parseInput (json : Value) : Option Input := do
  let total ← totalRange.read json "totalTestosteroneNmolL"
  let shbg ← shbgRange.read json "shbgNmolL"
  let albumin ← albuminRange.read json "albuminGDl"
  return ⟨total, shbg, albumin⟩

private def testosteroneMolarMass : Float := 288.42
def albuminMolarMass : Nat := 69000

def albuminAssociationLPerMol : Nat := 36000
def shbgAssociationLPerMol : Nat := 1000000000

theorem equilibrium_binding_constants :
    albuminAssociationLPerMol = 36 * 1000 ∧ shbgAssociationLPerMol = 10 ^ 9 := by decide

theorem albumin_example_ratio :
    0 < albuminMolarMass ∧
      albuminAssociationLPerMol * 43 * 23 = 516 * albuminMolarMass := by decide

theorem mass_balance_quadratic (a k shbg total free : Int) :
    a * k * free * free + (a + k * shbg - k * total) * free - total = 0 ↔
      total * (1 + k * free) = a * free * (1 + k * free) + k * shbg * free := by
  grind

theorem quadratic_root_conjugates (a k total linear root : Int)
    (discriminant : root * root = linear * linear + 4 * a * k * total) :
    (linear + root) * (root - linear) = 4 * a * k * total := by
  grind

theorem free_bioavailable_total_order (a k shbg total free : Int) (albuminFactor : 1 ≤ a)
    (association : 0 ≤ k) (shbgNonnegative : 0 ≤ shbg) (freeNonnegative : 0 ≤ free)
    (balance : total * (1 + k * free) = a * free * (1 + k * free) + k * shbg * free) :
    free ≤ a * free ∧ a * free ≤ total := by
  have boundShbgNonnegative := Int.mul_nonneg (Int.mul_nonneg association shbgNonnegative) freeNonnegative
  have denominatorPositive : 0 < 1 + k * free := by
    have := Int.mul_nonneg association freeNonnegative
    omega
  have comparison : (a * free) * (1 + k * free) ≤ total * (1 + k * free) := by omega
  exact ⟨by simpa using Int.mul_le_mul_of_nonneg_right albuminFactor freeNonnegative,
    Int.le_of_mul_le_mul_right comparison denominatorPositive⟩

structure RawResult where
  freeNmolL : Float
  freePgMl : Float
  bioavailableNmolL : Float
  bioavailableNgDl : Float
  freeFractionPercent : Float
  bioavailableFractionPercent : Float

def solve (input : Input) : RawResult :=
  let totalMolL := input.total.toFloat * 1e-9
  let shbgMolL := input.shbg.toFloat * 1e-9
  let albuminMolL := (input.albumin.toFloat * 10) / Float.ofNat albuminMolarMass
  let ka := Float.ofNat albuminAssociationLPerMol
  let ks := Float.ofNat shbgAssociationLPerMol
  let albuminFactor := 1 + ka * albuminMolL
  let linear := albuminFactor + ks * shbgMolL - ks * totalMolL
  let discriminant := linear * linear + 4 * albuminFactor * ks * totalMolL
  let freeMolL := (2 * totalMolL) / (linear + discriminant.sqrt)
  let albuminBoundMolL := ka * freeMolL * albuminMolL
  let freeNmolL := freeMolL * 1e9
  let bioavailableNmolL := (freeMolL + albuminBoundMolL) * 1e9
  { freeNmolL := freeNmolL
    freePgMl := freeNmolL * testosteroneMolarMass
    bioavailableNmolL := bioavailableNmolL
    bioavailableNgDl := (bioavailableNmolL * testosteroneMolarMass) / 10
    freeFractionPercent := (freeNmolL / input.total.toFloat) * 100
    bioavailableFractionPercent := (bioavailableNmolL / input.total.toFloat) * 100 }

private def extremeWarnings (input : Input) : Array ClinicalWarning :=
  let total := input.total.toFloat
  let shbg := input.shbg.toFloat
  let albumin := input.albumin.toFloat
  if total ≤ 0.5 ∨ 150 ≤ total ∨ shbg ≤ 2 ∨ 250 ≤ shbg ∨ albumin ≤ 1.5 ∨ 6 ≤ albumin then
    #[{
      level := .caution
      message := "Há um valor próximo do limite de plausibilidade aceito; confirme unidade, horário e laudo antes de interpretar. O resultado permanece uma estimativa matemática, sem validação clínica específica para esse extremo." }]
  else #[]

def interpretation (input : Input) (raw : RawResult) : ClinicalInterpretation :=
  let freeText := (formatFixedValue raw.freeFractionPercent 2).replace "." ","
  let bioavailableText := (formatFixedValue raw.bioavailableFractionPercent 1).replace "." ","
  { severity := .none
    summary := "Estimativa de testosterona livre e biodisponível pelo modelo de Vermeulen; interprete com o intervalo do laboratório e o quadro clínico."
    recommendationLevel := .consider
    recommendations := #[
      "Use como estimativa quando testosterona livre por método de referência (preferencialmente diálise de equilíbrio com LC-MS/MS) não estiver disponível.",
      "Para investigação de hipogonadismo masculino, correlacione sintomas, idade, sexo, horário da coleta, SHBG, albumina e método do laboratório; confirme testosterona total baixa em uma segunda coleta matinal antes de condutas.",
      s!"A fração livre calculada é {freeText}% e a biodisponível {bioavailableText}%; não use esses percentuais isoladamente para indicar tratamento."
    ]
    warnings := #[
      { level := .info
        message := "O cálculo usa testosterona total, SHBG e albumina sérica medidas em equilíbrio de massa (Ka albumina 3,6 × 10⁴ L/mol; Ks SHBG 1,0 × 10⁹ L/mol). Não atribui faixa de normalidade nem diagnóstico." },
      { level := .caution
        message := "É uma estimativa, não uma concentração medida. Imunoensaios diretos de testosterona livre são pouco confiáveis; quando houver discordância clínica, gestação ou necessidade decisória, prefira método de referência e orientação especializada." },
      { level := .caution
        message := "O estudo original encontrou discrepância na gestação, quando o estradiol ocupa sítios do SHBG. O modelo não foi validado aqui para gestantes, crianças/adolescentes, doença crítica ou alterações importantes de proteínas ligadoras." }
    ] ++ extremeWarnings input }

theorem result_has_no_diagnostic_severity (input : Input) (raw : RawResult) :
    (interpretation input raw).severity = .none := by simp [interpretation]

def calculate (input : Input) : SimpleClinicalResult :=
  let raw := solve input
  let freeNmol := floatRoundedToJsonNum raw.freeNmolL 4
  let freePg := floatRoundedToJsonNum raw.freePgMl 1
  let bioNmol := floatRoundedToJsonNum raw.bioavailableNmolL 3
  let bioNg := floatRoundedToJsonNum raw.bioavailableNgDl 1
  let freeFraction := floatRoundedToJsonNum raw.freeFractionPercent 2
  let bioFraction := floatRoundedToJsonNum raw.bioavailableFractionPercent 1
  { title := "Testosterona livre calculada"
    value := .num freePg
    unit := some "pg/mL"
    tone := .info
    metrics := some #[
      { label := "Livre", value := .num freeNmol, unit := some "nmol/L" },
      { label := "Biodisponível", value := .num bioNg, unit := some "ng/dL" },
      { label := "Fração livre", value := .num freeFraction, unit := some "%" },
      { label := "Fração biodisponível", value := .num bioFraction, unit := some "%" }
    ]
    breakdown := some #[
      { label := "Testosterona total", value := .num input.total, unit := some "nmol/L" },
      { label := "SHBG", value := .num input.shbg, unit := some "nmol/L" },
      { label := "Albumina", value := .num input.albumin, unit := some "g/dL" },
      { label := "Modelo", value := .str "Vermeulen (equilíbrio de massa)" },
      { label := "Ka testosterona–albumina", value := .str "3,6 × 10⁴ L/mol" },
      { label := "Ks testosterona–SHBG", value := .str "1,0 × 10⁹ L/mol" }
    ]
    interpretation := interpretation input raw
    extraFields := #[
      ("freeTestosteroneNmolL", .num freeNmol), ("freeTestosteronePgMl", .num freePg),
      ("bioavailableTestosteroneNmolL", .num bioNmol), ("bioavailableTestosteroneNgDl", .num bioNg),
      ("freeFractionPercent", .num freeFraction), ("bioavailableFractionPercent", .num bioFraction)
    ] }

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "vermeulen_binding_constants", "albumin_example_ratio", "algebraic_mass_balance_quadratic_equivalence", "quadratic_conjugate_identity",
      "exact_mass_balance_orders_free_bioavailable_and_total_concentrations", "no_diagnostic_severity"
    ]
    unverifiedScope := #[
      "The mass-balance and root identities are exact. Binary64 square root, unit conversions and rounding are checked empirically.",
      "Measured albumin is converted using 69,000 g/mol per Vermeulen Eq. III. The ISSAM web script uses an approximate albumin conversion and rounded testosterone unit conversions.",
      "The caller supplies measured total testosterone, SHBG and albumin. Plausibility limits are not normal ranges. Pregnancy, children, critical illness and materially altered binding are outside the confirmed scope.",
      "The results estimate free and non-SHBG-bound testosterone. Analytical variation and clinical interpretation require the sampling context, reference method and appropriate laboratory ranges."
    ] }

def evaluateJson (json : Value) : Value :=
  match parseInput json with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe testosterona total, SHBG e albumina medidas, em unidades corretas e dentro de faixas plausíveis (valores zero ou não numéricos não são aceitos)."
  | some input => okEnvelope calculatorId clinicalVersion verification (calculate input).toJson

def evidence : ScientificEvidence :=
  { sources := #[
      { id := "ref-1"
        citation := "Vermeulen A, Verdonck L, Kaufman JM. J Clin Endocrinol Metab. 1999;84:3666–3672. https://pubmed.ncbi.nlm.nih.gov/10523012/"
        url := "https://pubmed.ncbi.nlm.nih.gov/10523012/"
        version := "1999" },
      { id := "ref-2"
        citation := "Södergård R, et al. J Steroid Biochem. 1982;16:801–810. https://pubmed.ncbi.nlm.nih.gov/7202083/"
        url := "https://pubmed.ncbi.nlm.nih.gov/7202083/"
        version := "1982" },
      { id := "ref-3"
        citation := "Endocrine Society. Testosterone therapy in men with hypogonadism. 2018. https://doi.org/10.1210/jc.2018-00229"
        url := "https://doi.org/10.1210/jc.2018-00229"
        version := "2018" },
      { id := "ref-4"
        citation := "Sociedade Brasileira de Diabetes. Hipogonadismo masculino na síndrome metabólica e DM2. https://diretriz.diabetes.org.br/hipogonadismo-masculino-na-sindrome-metabolica-e-dm2/"
        url := "https://diretriz.diabetes.org.br/hipogonadismo-masculino-na-sindrome-metabolica-e-dm2/"
        version := "Diretriz SBD 2024/2025" },
      { id := "ref-5"
        citation := "SBEM/SBU/ABEMSS. Joint Position Statement on Male Hypogonadism. 2026. https://pmc.ncbi.nlm.nih.gov/articles/PMC13124176/"
        url := "https://pmc.ncbi.nlm.nih.gov/articles/PMC13124176/"
        version := "2026 (PMC13124176)" },
      { id := "issam-ghent"
        citation := "University Hospital of Ghent / ISSAM. Free & Bioavailable Testosterone Calculator — Explanation and examples (Vermeulen et al., 1999). https://www.issam.ch/freetesuit.htm"
        url := "https://www.issam.ch/freetesuit.htm"
        version := "Hormonology Department, University Hospital of Ghent / ISSAM (consultado em 2026-11-21)" }
    ]
    claims := #[
      { id := "binding-equilibrium"
        kind := .formula
        statement := "A estimativa usa balanço de massas com Ka=3,6×10⁴ L/mol para albumina e Ks=10⁹ L/mol para SHBG; livre e biodisponível derivam da mesma solução."
        sources := #[
          { sourceId := "issam-ghent", locator := "Equações (1)–(3) e exemplo resolvido: [T] = [S] + [SA] + [SP], KA = 3,6×10⁴ L/mol, K_SHBG = 10⁹ M⁻¹, [Bio T] = [S] + [SA] e equação quadrática" },
          { sourceId := "ref-1", locator := "Resumo: cálculo de testosterona livre e não ligada à SHBG a partir de testosterona total, SHBG e albumina" },
          { sourceId := "ref-2", locator := "Resumo: modelo de equilíbrio de ligação da testosterona à SHBG/TeBG e à albumina a 37 °C" }
        ]
        declarations := #["MedCalc.Calculators.Testosterone.albuminAssociationLPerMol", "MedCalc.Calculators.Testosterone.shbgAssociationLPerMol", "MedCalc.Calculators.Testosterone.solve"]
        theorems := #["MedCalc.Calculators.Testosterone.equilibrium_binding_constants", "MedCalc.Calculators.Testosterone.mass_balance_quadratic", "MedCalc.Calculators.Testosterone.quadratic_root_conjugates", "MedCalc.Calculators.Testosterone.free_bioavailable_total_order"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 na documentação matemática oficial do calculador de Ghent/ISSAM (citado pela SBD e pela SBEM 2026) e nos resumos de Vermeulen 1999 e Södergård 1982: constantes Ka = 3,6×10⁴ L/mol e Ks = 10⁹ L/mol, equação quadrática de balanço de massa e definição de testosterona biodisponível como livre mais ligada à albumina." },
      { id := "albumin-variant"
        kind := .formula
        statement := "A albumina medida é convertida de g/dL para mol/L por 10/69.000, conforme a Eq. III de Vermeulen."
        sources := #[
          { sourceId := "ref-1", locator := "p. 3667, Eq. III: AT/FT = Ka·Ca e massa molar 69.000 g/mol. Resultados, primeiro experimento: concentração de albumina medida." },
          { sourceId := "issam-ghent", locator := "Seção Albumin e Eq. (1): 4,3 g/dL, massa molar 69.000 g/mol e razão [SA]/[S] apresentada como 22,43." }
        ]
        declarations := #["MedCalc.Calculators.Testosterone.solve"]
        theorems := #["MedCalc.Calculators.Testosterone.albumin_example_ratio"]
        support := .sourceVerified
        notes := "Conferido na Eq. III do artigo original e na seção Albumin de Ghent/ISSAM. Para 4,3 g/dL, a razão exata é 516/23, arredondada para 22,43. O JavaScript de freetesto.htm usa 0,000145 em lugar de 10/69.000 mol/L por g/dL, resultando em 22,446." },
      { id := "population-limits"
        kind := .domain
        statement := "A aplicação é uma estimativa em amostras adultas não gestantes com proteínas ligadoras medidas; gestação, doença crítica e proteínas muito alteradas podem comprometer a aplicabilidade."
        sources := #[
          { sourceId := "ref-1", locator := "Resumo: concordância com diálise de equilíbrio exceto na gestação, pela ocupação do SHBG por estradiol" },
          { sourceId := "ref-3", locator := "Resumo: indicação de testosterona livre por diálise de equilíbrio ou fórmula acurada quando SHBG está alterada ou TT é limítrofe" },
          { sourceId := "ref-5", locator := "PMC13124176, seção de diagnóstico laboratorial: condições que alteram SHBG, vedação de coleta em doença aguda e uso da equação de Vermeulen com SHBG e albumina medidas" }
        ]
        declarations := #["MedCalc.Calculators.Testosterone.parseInput", "MedCalc.Calculators.Testosterone.interpretation", "MedCalc.Calculators.Testosterone.calculate"]
        theorems := #[]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 no resumo de Vermeulen 1999 (exceção na gestação), no resumo da Endocrine Society 2018 e no texto integral do posicionamento SBEM/SBU/ABEMSS 2026 (PMC13124176). Idade, sexo, gestação, horário e método analítico não são entradas; o software não consegue confirmar todas essas condições." },
      { id := "no-diagnosis-from-estimate"
        kind := .recommendation
        statement := "A estimativa não define hipogonadismo ou tratamento; concentrações, sintomas, repetição de coleta e método laboratorial precisam ser interpretados em conjunto."
        sources := #[
          { sourceId := "ref-3", locator := "Resumo: diagnóstico exige sinais/sintomas e confirmação em duas coletas matinais em jejum" },
          { sourceId := "ref-4", locator := "Recomendações R1–R3 e seção SHBG e Testosterona livre: cálculo de Vermeulen com TT, SHBG e albumina e inadequação de imunoensaio direto" },
          { sourceId := "ref-5", locator := "PMC13124176, seção de diagnóstico: coleta matinal confirmada em segunda amostra, correlação clínica e limitações analíticas" }
        ]
        declarations := #["MedCalc.Calculators.Testosterone.interpretation", "MedCalc.Calculators.Testosterone.calculate"]
        theorems := #["MedCalc.Calculators.Testosterone.result_has_no_diagnostic_severity"]
        support := .sourceVerified
        notes := "Conferido em 2026-11-21 na Endocrine Society 2018, na diretriz SBD 2024/2025 e no posicionamento SBEM/SBU/ABEMSS 2026 (PMC13124176)." }
    ]
    publicDocs := #[
      { method := "Estimativa de testosterona livre e biodisponível pelo modelo de equilíbrio de massa de Vermeulen a partir de testosterona total, SHBG e albumina."
        population := "Adultos não gestantes com proteínas ligadoras medidas. A interface não coleta sexo, idade, horário, método analítico ou doença crítica, portanto não classifica normalidade."
        variant := "Equações III e IV de Vermeulen (1999) com albumina medida obrigatória e massa molar de 69.000 g/mol."
        calculation := "Resolve a raiz positiva do balanço Ttotal = Tlivre + Ka·Alb·Tlivre + (Ks·SHBG·Tlivre)/(1+Ks·Tlivre), com Ka=3,6×10⁴ L/mol e Ks=1,0×10⁹ L/mol; biodisponível = livre + ligada à albumina. Conversões usam massa molar T=288,42 g/mol e albumina=69.000 g/mol."
        thresholds := "Não há faixa de normalidade ou cutoff terapêutico. Limites de entrada são envelopes técnicos de plausibilidade."
        interpretation := "Resultado calculado deve ser lido com sintomas, laboratório/método, horário e referência apropriada; quando precisão é decisiva ou há discordância clínica, considerar método de referência/especialista."
        limitations := "Modelo simplifica ligação proteica e propaga erro de TT/SHBG/albumina. Vermeulen observou discrepância em gestação. Imunoensaios diretos de testosterona livre e cálculo não são intercambiáveis com diálise de equilíbrio."
        inputs := #[
          { label := "Testosterona total", unit := "nmol/L" },
          { label := "SHBG", unit := "nmol/L" },
          { label := "Albumina", unit := "g/dL" }
        ]
        sources := #[
          { id := "vermeulen1999"
            reference := .evidence "ref-1" (some "Vermeulen A, Verdonck L, Kaufman JM. A critical evaluation of simple methods for the estimation of free testosterone in serum. JCEM. 1999;84:3666–3672.") none
            role := "definition"
            supports := #["method", "population", "inputs", "calculation", "interpretation", "limitations", "variant"]
            checkStatus := "abstract-checked"
            checkedOn := "2026-11-21"
            checkNote := "Resumo original conferido no PubMed: testosterona livre e não ligada à SHBG calculadas a partir de testosterona total, SHBG e albumina concordam com diálise de equilíbrio e precipitação com sulfato de amônio, exceto na gestação." },
          { id := "issamVermeulen"
            reference := .evidence "issam-ghent" (some "University Hospital of Ghent / ISSAM. Free & Bioavailable Testosterone Calculator — Explanation and examples (Vermeulen et al., 1999).") none
            role := "definition"
            supports := #["calculation", "limitations", "variant"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Página matemática e script de Ghent/ISSAM (citados pelas diretrizes SBD, SBEM 2026 e EAU 2026) conferidos: [T] = [S] + [SA] + [SP], [Bio T] = [S] + [SA], Ka = 3,6×10⁴ L/mol, Ks = 10⁹ L/mol e equação quadrática; o exemplo oficial explicita peso molecular da albumina de 69.000 g/mol." },
          { id := "sbemHypogonadism2026"
            reference := .evidence "ref-5" (some "SBEM/SBU/ABEMSS. Care of Patients with Male Hypogonadism: Joint Position Statement. 2026.") none
            role := "context"
            supports := #["population", "interpretation", "limitations"]
            checkStatus := "relevant-content-checked"
            checkedOn := "2026-11-21"
            checkNote := "Texto integral PMC13124176 conferido: recomenda dosar SHBG e albumina para estimar testosterona livre pela equação de Vermeulen quando a testosterona total é limítrofe (264–350 ng/dL) ou há condições que alteram SHBG, vedando coleta em doença aguda e exigindo confirmação matinal." }
        ]
        correspondence :=
          { status := "matched"
            summary := "As constantes e a equação correspondem ao artigo e à descrição matemática da ISSAM. Para albumina de 4,3 g/dL, a razão ligada/livre é 22,43 após arredondamento. O JavaScript da ISSAM usa conversões de unidade aproximadas." } }
    ] }

def descriptor : CalculatorDescriptor :=
  let nmol := (NumberRange.fromNats 0 200).schema
  let pgMl := (NumberRange.fromNats 0 57684).schema
  let ngDl := (NumberRange.mk (JsonNum.ofNat 0) (JsonNum.ofScaled 57684 1)).schema
  let percent := (NumberRange.fromNats 0 100).schema
  { id := calculatorId
    name := "Testosterona Livre e Biodisponível"
    category := "endocrine-metabolic-nutrition"
    description := "Estima testosterona livre e biodisponível pelo modelo de Vermeulen em adultos não gestantes; não classifica normalidade"
    clinicalVersion := clinicalVersion
    verification := verification
    references := #[
      "Vermeulen A, Verdonck L, Kaufman JM. J Clin Endocrinol Metab. 1999;84:3666–3672. https://pubmed.ncbi.nlm.nih.gov/10523012/",
      "Södergård R, et al. J Steroid Biochem. 1982;16:801–810. https://pubmed.ncbi.nlm.nih.gov/7202083/",
      "Endocrine Society. Testosterone therapy in men with hypogonadism. 2018. https://doi.org/10.1210/jc.2018-00229",
      "Sociedade Brasileira de Diabetes. Hipogonadismo masculino na síndrome metabólica e DM2. https://diretriz.diabetes.org.br/hipogonadismo-masculino-na-sindrome-metabolica-e-dm2/",
      "SBEM/SBU/ABEMSS. Joint Position Statement on Male Hypogonadism. 2026. https://pmc.ncbi.nlm.nih.gov/articles/PMC13124176/",
      "University Hospital of Ghent / ISSAM. Free & Bioavailable Testosterone Calculator — Explanation and examples (Vermeulen et al., 1999). https://www.issam.ch/freetesuit.htm"
    ]
    inputSchemaJson := Schema.object #[("totalTestosteroneNmolL", totalRange.schema), ("shbgNmolL", shbgRange.schema),
      ("albuminGDl", albuminRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("freeTestosteroneNmolL", nmol), ("freeTestosteronePgMl", pgMl), ("bioavailableTestosteroneNmolL", nmol),
      ("bioavailableTestosteroneNgDl", ngDl), ("freeFractionPercent", percent), ("bioavailableFractionPercent", percent)
    ] pgMl
    evaluate := evaluateJson }

end MedCalc.Calculators.Testosterone
