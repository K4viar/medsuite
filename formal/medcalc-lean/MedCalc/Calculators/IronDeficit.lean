module

public import MedCalc.Math
public import MedCalc.Types

public section

namespace MedCalc.Calculators.IronDeficit

open MedCalc.Json MedCalc.Math MedCalc.Types

def calculatorId := "deficit-de-ferro-corporal"
def clinicalVersion := "1.1.0"

def weightRange := NumberRange.fromNats 1 500
def hemoglobinRange := NumberRange.fromNats 0 25
def storesRange := NumberRange.fromNats 0 2000

structure Input where
  weight : JsonNum
  current : JsonNum
  target : JsonNum
  stores : JsonNum

def validHemoglobinPair (current target : JsonNum) : Bool :=
  (ExactRat.ofJsonNum current).le (ExactRat.ofJsonNum target)

def parseInput (input : Value) : Option Input := do
  let weight ← weightRange.read input "weightKg"
  let current ← hemoglobinRange.read input "currentHemoglobinGdl"
  let target ← hemoglobinRange.read input "targetHemoglobinGdl"
  let stores ← storesRange.read input "ironStoresMg"
  if validHemoglobinPair current target then some {weight, current, target, stores} else none

def hemoglobinIron (weight gap : Float) : Float := weight * gap * 2.4

def usesWeightSpecificGuidance (weight : JsonNum) : Bool :=
  (ExactRat.ofJsonNum weight).lt (ExactRat.ofNat 35)

def resultTone (total : Float) : Tone := if total > 0 then .warning else .neutral

private def warnings (weight : JsonNum) : Array ClinicalWarning :=
  let standard : Array ClinicalWarning := #[
    { level := .caution
      message := "Este é um déficit corporal total estimado, não uma dose, volume ou esquema de infusão. Não administre o valor calculado sem selecionar um produto e conferir sua bula, limite por administração, intervalo e protocolo local." },
    { level := .caution
      message := "Confirme deficiência de ferro (por exemplo, ferritina e índice de saturação da transferrina [IST]) e a etiologia da anemia antes de tratar; descarte anemia não ferropriva, sobrecarga de ferro e hipersensibilidade. Ferro parenteral exige ambiente e monitorização apropriados." }]
  if usesWeightSpecificGuidance weight then
    standard.push
      { level := .caution
        message := "Para peso abaixo de 35 kg, alvo de hemoglobina e depósito variam entre produtos e populações; confirme os valores informados no protocolo aplicável. A ficha técnica do Venofer usa alvo de 13 g/dL e depósito de 15 mg/kg, e não deve ser aplicada automaticamente a outros produtos." }
  else standard

def calculate (input : Input) : SimpleClinicalResult :=
  let gap := input.target.toFloat - input.current.toFloat
  let component := hemoglobinIron input.weight.toFloat gap
  let total := component + input.stores.toFloat
  let shown := floatRoundedToJsonNum total 0
  let shownGap := floatRoundedToJsonNum gap 2
  { title := "Déficit total estimado de ferro"
    value := .num shown
    unit := some "mg"
    tone := resultTone total
    metrics := some #[
      { label := "Peso usado", value := .num input.weight, unit := some "kg" },
      { label := "Hemoglobina atual", value := .num input.current, unit := some "g/dL" },
      { label := "Hemoglobina alvo", value := .num input.target, unit := some "g/dL" },
      { label := "Déficit de hemoglobina", value := .num shownGap, unit := some "g/dL" },
      { label := "Ferro para reposição das reservas", value := .num input.stores, unit := some "mg" }]
    breakdown := some #[
      { label := "Ferro para corrigir Hb (fator 2,4)", value := .num (floatRoundedToJsonNum component 0), unit := some "mg" },
      { label := "Ferro para reposição das reservas", value := .num input.stores, unit := some "mg" }]
    interpretation :=
      { severity := .none
        summary := s!"Déficit corporal total estimado de ferro: {shown.toString} mg."
        recommendationLevel := .notApplicable
        recommendations := #[
          "Defina peso de referência e hemoglobina alvo conforme população e protocolo (na gestação, o PCDT brasileiro orienta peso pré-gestacional).",
          "Use o resultado apenas como estimativa aritmética; a reposição, a divisão em aplicações e a monitorização devem seguir o produto e o protocolo prescritos."]
        warnings := warnings input.weight }
    extraFields := #[("totalIronDeficitMg", .num shown), ("hemoglobinDeficitGdl", .num shownGap)] }

theorem ganzoni_hemoglobin_factor (weight gap : Float) :
    hemoglobinIron weight gap = weight * gap * 2.4 := by
  rfl

theorem accepts_nondecreasing_hemoglobin (current target : JsonNum) :
    validHemoglobinPair current target = true ↔
      (ExactRat.ofJsonNum current).leProp (ExactRat.ofJsonNum target) := by
  simp [validHemoglobinPair, ExactRat.le, ExactRat.leProp]

theorem weight_guidance_below_35 (weight : JsonNum) :
    usesWeightSpecificGuidance weight = true ↔
      (ExactRat.ofJsonNum weight).ltProp (ExactRat.ofNat 35) := by
  simp [usesWeightSpecificGuidance, ExactRat.lt, ExactRat.ltProp]

theorem positive_unrounded_estimate_warns (total : Float) :
    resultTone total = .warning ↔ 0 < total := by
  by_cases positive : 0 < total <;> simp [resultTone, positive]

def verification : VerificationReport :=
  { status := .partiallyVerified
    provenProperties := #[
      "ganzoni_hemoglobin_iron_factor_2_4",
      "target_at_least_measured",
      "product_guidance_below_35_kg",
      "tone_uses_positive_unrounded_estimate"
    ]
    unverifiedScope := #[
      "Binary64 calculation and integer rounding have no proved precision bound. The result estimates total iron deficit.",
      "The caller chooses weight, target and storage iron. The calculator does not select an iron formulation, dose, route or administration interval."] }

def evaluate (input : Value) : Value :=
  match parseInput input with
  | none => errorEnvelope calculatorId clinicalVersion "INVALID_INPUT"
      "Informe peso, hemoglobina atual, alvo e reserva de ferro plausíveis."
  | some parsed => okEnvelope calculatorId clinicalVersion verification (calculate parsed).toJson

def evidence : ScientificEvidence := {
  sources := #[
    { id := "reference-1"
      citation := "Ganzoni AM. Intravenous iron-dextran: therapeutic and experimental possibilities. Schweiz Med Wochenschr. 1970;100:301–303. PMID 5413918."
      url := "https://pubmed.ncbi.nlm.nih.gov/5413918/"
      version := "Ganzoni AM. Schweiz Med Wochenschr 1970;100(7):301–303 (PMID 5413918)" },
    { id := "reference-2"
      citation := "Children’s Hospital of Philadelphia. Iron Deficiency with or without Anemia Clinical Pathway. IV Iron Therapy, Step 1 and cases 1–3."
      url := "https://www.chop.edu/clinical-pathway/iron-deficiency-with-without-anemia-iron-therapy-iv"
      version := "Via clínica do CHOP, IV Iron Therapy. Consultada em 21/11/2026." },
    { id := "venofer-aemps"
      citation := "AEMPS/CIMA. Venofer 20 mg/mL, ficha técnica, seção 4.2. https://cima.aemps.es/cima/dochtml/ft/64000/FT_64000.html"
      url := "https://cima.aemps.es/cima/dochtml/ft/64000/FT_64000.html"
      version := "Ficha técnica CIMA/AEMPS nº 64.000, seção 4.2 Posología y forma de administración" },
    { id := "pcdt-adf"
      citation := "Ministério da Saúde (Brasil). PCDT Anemia por Deficiência de Ferro. Portaria SAS/MS nº 1.247/2014. https://www.gov.br/saude/pt-br/assuntos/pcdt/a/anemia-deficiencia-de-ferro"
      url := "https://www.gov.br/saude/pt-br/assuntos/pcdt/a/anemia-deficiencia-de-ferro"
      version := "Portaria SAS/MS nº 1.247/2014, seção 8.4 Esquemas de administração, p. 36" }
  ]
  claims := #[
    { id := "formula-1"
      kind := .formula
      statement := "A estimativa de Ganzoni usa peso × diferença de hemoglobina em g/dL ×2,4, acrescida da reserva de ferro explicitamente informada."
      sources := #[
        { sourceId := "reference-2", locator := "Step 1, Calculate the Total Iron Deficit, e três exemplos de cálculo na via pediátrica" },
        { sourceId := "venofer-aemps", locator := "§4.2 Posología: Déficit total de hierro [mg] = peso corporal [kg] × (Hb objetivo − Hb real) [g/dL] × 2,4 + depósito de hierro [mg]; derivação do fator 2,4 e limiar de 35 kg" },
        { sourceId := "pcdt-adf", locator := "§8.4 Esquemas de administração, p. 36: Ferro (mg) = (Hb desejada conforme sexo e idade − Hb atual em g/dL) × Peso corporal (kg) × 2,4 + 500 mg; peso pré-gestacional em gestantes" }
      ]
      declarations := #["MedCalc.Calculators.IronDeficit.hemoglobinIron", "MedCalc.Calculators.IronDeficit.calculate"]
      theorems := #["MedCalc.Calculators.IronDeficit.ganzoni_hemoglobin_factor"]
      support := .sourceVerified
      notes := "Conferido em 2026-11-21 na ficha técnica oficial CIMA/AEMPS do Venofer (§4.2) e no PCDT brasileiro de Anemia por Deficiência de Ferro (§8.4, p. 36). O registro PubMed de Ganzoni 1970 (PMID 5413918) não traz resumo textual; a equação em g/dL com fator 2,4 e as convenções de alvo/depósito (<35 kg vs ≥35 kg no Venofer; peso antes da gestação e teto de 300 mg por infusão no PCDT) foram conferidas diretamente nessas duas fontes regulatórias." },
    { id := "domain-2"
      kind := .domain
      statement := "O app exige Hb alvo não inferior à observada e reserva explícita; abaixo de 35 kg acrescenta orientação específica, sem presumir automaticamente uma reserva universal."
      sources := #[]
      declarations := #["MedCalc.Calculators.IronDeficit.validHemoglobinPair", "MedCalc.Calculators.IronDeficit.parseInput", "MedCalc.Calculators.IronDeficit.usesWeightSpecificGuidance", "MedCalc.Calculators.IronDeficit.resultTone"]
      theorems := #["MedCalc.Calculators.IronDeficit.accepts_nondecreasing_hemoglobin", "MedCalc.Calculators.IronDeficit.weight_guidance_below_35", "MedCalc.Calculators.IronDeficit.positive_unrounded_estimate_warns"]
      support := .projectDecision
      notes := "Escolha de implementação; não constitui validação clínica independente. A quantidade estimada não é uma prescrição de produto, dose por aplicação ou velocidade de infusão; esses elementos dependem de fonte específica da formulação." }
  ]
  publicDocs := #[
    { method := "Estimativa aritmética do déficit corporal total de ferro pela fórmula de Ganzoni; não é uma prescrição de ferro intravenoso."
      population := "Pessoa em quem peso de referência, hemoglobina atual, alvo e depósito de ferro foram definidos clinicamente. O módulo não infere idade, sexo, gestação, etiologia ou produto de ferro."
      variant := "Ganzoni em g/dL com fator 2,4 e depósito explícito informado pelo usuário."
      calculation := "Déficit total (mg) = peso(kg) × [Hb alvo − Hb atual](g/dL) × 2,4 + depósito(mg). O total é arredondado ao mg apenas para exibição."
      thresholds := "Não há faixas prognósticas. O schema exige Hb alvo ≥ Hb atual. Guardrails de peso/Hb/depósito são técnicos, não limites de dose."
      interpretation := "O resultado é necessidade corporal total estimada. Produto, dose por administração, frequência e via devem seguir protocolo/bula; o número não equivale a uma dose única."
      limitations := "Alvo, peso e depósito dependem de população/produto. Venofer, por exemplo, publica convenções específicas por peso; a interface deliberadamente exige esses valores e não os imputa. Confirmar deficiência e contraindicações antes de tratamento."
      inputs := #[
        { label := "Peso de referência", unit := "kg" },
        { label := "Hemoglobina atual", unit := "g/dL" },
        { label := "Hemoglobina alvo", unit := "g/dL" },
        { label := "Depósito/reserva a repor", unit := "mg de ferro" }
      ]
      sources := #[
        { id := "ganzoni1970"
          reference := .evidence "reference-1" (some "Ganzoni AM. Eisen-Dextran intravenös: therapeutische und experimentelle Möglichkeiten. Schweiz Med Wochenschr. 1970;100(7):301–303. PMID: 5413918.") none
          role := "context"
          supports := #["method", "variant"]
          checkStatus := "metadata-checked"
          checkedOn := "2026-11-21"
          checkNote := "Registro bibliográfico original conferido no PubMed (sem resumo textual); a equação em g/dL com fator 2,4 foi conferida diretamente na ficha técnica CIMA/AEMPS e no PCDT brasileiro." },
        { id := "venoferGanzoni"
          reference := .evidence "venofer-aemps" (some "AEMPS/CIMA. Venofer 20 mg/mL, ficha técnica, seção 4.2.") none
          role := "definition"
          supports := #["method", "inputs", "calculation", "limitations", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Seção 4.2 conferida integralmente: peso×(Hb alvo−Hb real)×2,4 + depósito, derivação do fator 2,4 (0,0034×0,07×1000×10) e convenções específicas do produto para <35 kg (Hb alvo 13 g/dL; depósito 15 mg/kg) e ≥35 kg (Hb alvo 15 g/dL; depósito 500 mg)." },
        { id := "brazilIronPcdt2014"
          reference := .evidence "pcdt-adf" (some "Ministério da Saúde. PCDT Anemia por Deficiência de Ferro. Portaria SAS/MS nº 1.247/2014, seção 8.4, p. 36.") none
          role := "context"
          supports := #["population", "inputs", "calculation", "interpretation", "limitations"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "Seção 8.4, p. 36, conferida: Ferro (mg) = (Hb desejada conforme sexo e idade − Hb atual em g/dL) × Peso corporal (kg) × 2,4 + 500 mg; orienta usar o peso de antes da gestação em gestantes e limita sacarato férrico a no máximo 300 mg por infusão com intervalo mínimo de 48 h." },
        { id := "chopIron"
          reference := .evidence "reference-2" (some "Children’s Hospital of Philadelphia. Iron Deficiency with or without Anemia Clinical Pathway. IV Iron Therapy.") none
          role := "definition"
          supports := #["calculation", "inputs", "variant"]
          checkStatus := "relevant-content-checked"
          checkedOn := "2026-11-21"
          checkNote := "O passo 1 explicita a fórmula em g/dL e as convenções de alvo e reserva de cada lado de 35 kg. Os casos 1–3 mostram como calcular o déficit." }
      ]
      correspondence :=
        { status := "matched"
          summary := "A fórmula executada corresponde exatamente à forma em g/dL publicada na ficha técnica CIMA/AEMPS (§4.2) e no PCDT brasileiro (§8.4, p. 36); o módulo exige alvo e depósito explícitos sem automatizar convenções específicas de produto." } }
  ] }

def descriptor : CalculatorDescriptor :=
  { id := calculatorId
    name := "Déficit de ferro corporal"
    category := "endocrine-metabolic-nutrition"
    description := "Déficit de ferro pela fórmula de Ganzoni em g/dL, com reserva informada."
    clinicalVersion
    verification
    references := #[
      "Ganzoni AM. Intravenous iron-dextran: therapeutic and experimental possibilities. Schweiz Med Wochenschr. 1970;100:301–303. PMID 5413918.",
      "Children’s Hospital of Philadelphia. Iron Deficiency with or without Anemia Clinical Pathway. IV Iron Therapy, Step 1 and cases 1–3.",
      "AEMPS/CIMA. Venofer 20 mg/mL, ficha técnica, seção 4.2. https://cima.aemps.es/cima/dochtml/ft/64000/FT_64000.html",
      "Ministério da Saúde (Brasil). PCDT Anemia por Deficiência de Ferro. Portaria SAS/MS nº 1.247/2014. https://www.gov.br/saude/pt-br/assuntos/pcdt/a/anemia-deficiencia-de-ferro"
    ]
    inputSchemaJson := Schema.object #[
      ("weightKg", weightRange.schema), ("currentHemoglobinGdl", hemoglobinRange.schema),
      ("targetHemoglobinGdl", hemoglobinRange.schema), ("ironStoresMg", storesRange.schema)]
    resultSchemaJson := SimpleClinicalResult.schema #[
      ("totalIronDeficitMg", (NumberRange.fromNats 0 32000).schema true),
      ("hemoglobinDeficitGdl", hemoglobinRange.schema)]
    evaluate }

end MedCalc.Calculators.IronDeficit
