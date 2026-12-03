import { crusadeInputSchema as schema0 } from "./apps/cardiovascular/acute-coronary-syndrome-risk/modes/crusade-sangramento-pos-iam/schema";
import { graceInputSchema as schema1 } from "./apps/cardiovascular/acute-coronary-syndrome-risk/modes/grace-escore-infarto-do-miocardio/schema";
import { heartScoreInputSchema as schema2 } from "./apps/cardiovascular/acute-coronary-syndrome-risk/modes/heart-score/schema";
import { timiStemiInputSchema as schema3 } from "./apps/cardiovascular/acute-coronary-syndrome-risk/modes/timi-no-iam-com-supra/schema";
import { timiNsteInputSchema as schema4 } from "./apps/cardiovascular/acute-coronary-syndrome-risk/modes/timi-no-iam-sem-supra/schema";
import { chadsVascInputSchema as schema5 } from "./apps/cardiovascular/atrial-fibrillation-risk/modes/chads-vasc/schema";
import { chads2InputSchema as schema6 } from "./apps/cardiovascular/atrial-fibrillation-risk/modes/chads2-escore/schema";
import { hasBledInputSchema as schema7 } from "./apps/cardiovascular/atrial-fibrillation-risk/modes/has-bled/schema";
import { framinghamInputSchema as schema8 } from "./apps/cardiovascular/cardiovascular-risk-lipids/modes/framingham-risco-de-doenca-cardiovascular/schema";
import { friedewaldInputSchema as schema9 } from "./apps/cardiovascular/cardiovascular-risk-lipids/modes/friedewald-ldl-colesterol/schema";
import { sampsonInputSchema as schema10 } from "./apps/cardiovascular/cardiovascular-risk-lipids/modes/sampson-nih-ldl/schema";
import { hcmRiskScdInputSchema as schema11 } from "./apps/cardiovascular/estratificacao-de-morte-subita-na-cardiomiopatia-hipertrofica-hcm-risk/schema";
import { ccsAnginaInputSchema as schema12 } from "./apps/cardiovascular/graduacao-na-angina-de-peito-ccs/schema";
import { nyhaInputSchema as schema13 } from "./apps/cardiovascular/heart-failure-risk/modes/classificacao-funcional-nyha/schema";
import { maggicInputSchema as schema14 } from "./apps/cardiovascular/heart-failure-risk/modes/maggic-insuficiencia-cardiaca/schema";
import { gwtgHfInputSchema as schema15 } from "./apps/cardiovascular/heart-failure-risk/modes/risco-de-mortalidade-na-ic-gwtg/schema";
import { meanArterialPressureInputSchema as schema16 } from "./apps/cardiovascular/pressao-arterial-media-pam/schema";
import { qtcInputSchema as schema17 } from "./apps/cardiovascular/qtc-arrhythmia-risk/modes/qtc/schema";
import { ventricularArrhythmiaRiskInputSchema as schema18 } from "./apps/cardiovascular/qtc-arrhythmia-risk/modes/risco-de-arritmia-ventricular/schema";
import { apacheInputSchema as schema19 } from "./apps/critical-care-sepsis/apache-ii/schema";
import { candidaScoreInputSchema as schema20 } from "./apps/critical-care-sepsis/candida-escore/schema";
import { ciwaArInputSchema as schema21 } from "./apps/critical-care-sepsis/ciwa-ar/schema";
import { news2InputSchema as schema22 } from "./apps/critical-care-sepsis/nacional-para-alerta-precoce-2-news-2/schema";
import { sapsIiInputSchema as schema23 } from "./apps/critical-care-sepsis/saps-ii-gravidade-em-cti/schema";
import { camIcuInputSchema as schema24 } from "./apps/critical-care-sepsis/sedation-delirium/modes/cam-icu-delirium/schema";
import { ramsayInputSchema as schema25 } from "./apps/critical-care-sepsis/sedation-delirium/modes/ramsay-sedacao/schema";
import { rassInputSchema as schema26 } from "./apps/critical-care-sepsis/sedation-delirium/modes/rass-agitacao-sedacao/schema";
import { sasInputSchema as schema27 } from "./apps/critical-care-sepsis/sedation-delirium/modes/sas-agitacao-sedacao/schema";
import { sevilleInputSchema as schema28 } from "./apps/critical-care-sepsis/sevilla-candidemia/schema";
import { sicInputSchema as schema29 } from "./apps/critical-care-sepsis/sic-sepsis-induced-coagulopathy/schema";
import { sofaInputSchema as schema30 } from "./apps/critical-care-sepsis/sofa/schema";
import { alvaradoInputSchema as schema31 } from "./apps/emergency-trauma/acute-appendicitis-risk/modes/alvarado-apendicite/schema";
import { appendicitisRiskInputSchema as schema32 } from "./apps/emergency-trauma/acute-appendicitis-risk/modes/appendicitis-risk/schema";
import { issInputSchema as schema33 } from "./apps/emergency-trauma/iss-gravidade-no-trauma/schema";
import { parklandInputSchema as schema34 } from "./apps/emergency-trauma/parkland-queimadura/schema";
import { sanFranciscoSyncopeInputSchema as schema35 } from "./apps/emergency-trauma/san-francisco-sincope/schema";
import { soreThroatInputSchema as schema36 } from "./apps/emergency-trauma/sore-throat/schema";
import { tashInputSchema as schema37 } from "./apps/emergency-trauma/tash-risco-de-transfusao-macica/schema";
import { traumaImagingRulesInputSchema as schema38 } from "./apps/emergency-trauma/trauma-imaging-rules/schema";
import { pecarnInputSchema as schema39 } from "./apps/emergency-trauma/trauma-imaging-rules/pecarn-head-trauma/schema";
import { ironDeficitInputSchema as schema40 } from "./apps/endocrine-metabolic-nutrition/deficit-de-ferro-corporal/schema";
import { estimatedAverageGlucoseInputSchema as schema41 } from "./apps/endocrine-metabolic-nutrition/diabetes-acute-metabolic/modes/glicemia-media-estimada-pela-hba1c/schema";
import { dkaSeverityInputSchema as schema42 } from "./apps/endocrine-metabolic-nutrition/diabetes-acute-metabolic/modes/gravidade-da-cetoacidose-diabetica/schema";
import { adultBodySizeInputSchema as schema43 } from "./apps/endocrine-metabolic-nutrition/imc-e-superficie-corporal/schema";
import { testosteroneInputSchema as schema44 } from "./apps/endocrine-metabolic-nutrition/testosterona-livre-e-biodisponivel/schema";
import { estimatedBloodVolumeInputSchema as schema45 } from "./apps/endocrine-metabolic-nutrition/volemia-estimada/schema";
import { bradenScaleInputSchema as schema46 } from "./apps/functional-palliative/braden-scale/schema";
import { barthelIndexInputSchema as schema47 } from "./apps/functional-palliative/functional-performance-status/modes/barthel-index/schema";
import { katzAdlInputSchema as schema48 } from "./apps/functional-palliative/functional-performance-status/modes/katz-adl/schema";
import { lawtonInputSchema as schema49 } from "./apps/functional-palliative/functional-performance-status/modes/lawton/schema";
import { ecogInputSchema as schema50 } from "./apps/functional-palliative/functional-performance-status/modes/performance-ecog/schema";
import { kpsInputSchema as schema51 } from "./apps/functional-palliative/functional-performance-status/modes/performance-karnofsky-kps/schema";
import { papInputSchema as schema52 } from "./apps/functional-palliative/palliative-prognosis/modes/prognostico-paliativo-pap/schema";
import { ppiInputSchema as schema53 } from "./apps/functional-palliative/palliative-prognosis/modes/prognostico-paliativo-ppi/schema";
import { bisapInputSchema as schema54 } from "./apps/gastro-hepatology/acute-pancreatitis-risk/modes/bisap-mortalidade-de-pancreatite/schema";
import { ransonInputSchema as schema55 } from "./apps/gastro-hepatology/acute-pancreatitis-risk/modes/ranson-pancreatite/schema";
import { maddreyInputSchema as schema56 } from "./apps/gastro-hepatology/alcoholic-hepatitis-risk/modes/maddrey-hepatopatia-alcoolica/schema";
import { lilleInputSchema as schema57 } from "./apps/gastro-hepatology/alcoholic-hepatitis-risk/modes/modelo-de-risco-de-lille/schema";
import { cdaiInputSchema as schema58 } from "./apps/gastro-hepatology/ibd-activity/modes/atividade-da-doenca-de-crohn-cdai/schema";
import { uceisInputSchema as schema59 } from "./apps/gastro-hepatology/ibd-activity/modes/gravidade-endoscopica-da-colite-ulcerativa-uceis/schema";
import { harveyBradshawInputSchema as schema60 } from "./apps/gastro-hepatology/ibd-activity/modes/harvey-bradshaw-para-doenca-de-crohn/schema";
import { mayoInputSchema as schema61 } from "./apps/gastro-hepatology/ibd-activity/modes/mayo-completo-para-ucu/schema";
import { childPughInputSchema as schema62 } from "./apps/gastro-hepatology/liver-cirrhosis-assessment/modes/child-pugh-cirrose/schema";
import { saagInputSchema as schema63 } from "./apps/gastro-hepatology/liver-cirrhosis-assessment/modes/gradiente-de-abumina-soro-ascite-gasa/schema";
import { meldInputSchema as schema64 } from "./apps/gastro-hepatology/liver-cirrhosis-assessment/modes/meld-meld-na-cirrose/schema";
import { fib4InputSchema as schema65 } from "./apps/gastro-hepatology/liver-fibrosis-risk/modes/fib-4/schema";
import { nafldFibrosisInputSchema as schema66 } from "./apps/gastro-hepatology/liver-fibrosis-risk/modes/fibrose-da-doenca-hepatica-gordurosa-nao-alcoolica/schema";
import { auditCInputSchema as schema67 } from "./apps/habits-screening-prevention/audit-c/schema";
import { cageInputSchema as schema68 } from "./apps/habits-screening-prevention/cage/schema";
import { cargaTabagicaInputSchema as schema69 } from "./apps/habits-screening-prevention/carga-tabagica/schema";
import { gad7InputSchema as schema70 } from "./apps/habits-screening-prevention/gad-7/schema";
import { phq9InputSchema as schema71 } from "./apps/habits-screening-prevention/phq-9/schema";
import { fagerstromInputSchema as schema72 } from "./apps/habits-screening-prevention/teste-de-fagerstrom/schema";
import { apgarInputSchema as schema73 } from "./apps/neonatal-pediatrics/apgar-score/schema";
import { bmiUniversalRequestSchema as schema74 } from "./apps/neonatal-pediatrics/bmi-universal/schema";
import { capurroSomaticInputSchema as schema75 } from "./apps/neonatal-pediatrics/capurro-gestational-age/modes/idade-gestacional-por-capurro-somatico/schema";
import { capurroNeurologicInputSchema as schema76 } from "./apps/neonatal-pediatrics/capurro-gestational-age/modes/ig-por-capurro-neurologico/schema";
import { newBallardInputSchema as schema77 } from "./apps/neonatal-pediatrics/capurro-gestational-age/modes/new-ballard-score/schema";
import { neonatalBilirubinRequestSchema as schema78 } from "./apps/neonatal-pediatrics/neonatal-bilirubin/schema";
import { pediatricFluidsInputSchema as schema79 } from "./apps/neonatal-pediatrics/pediatric-bedside-support/modes/pediatric-fluids/schema";
import { pediatricEtTubeInputSchema as schema80 } from "./apps/neonatal-pediatrics/pediatric-bedside-support/modes/tamanho-de-tot-em-pediatria/schema";
import { pediatricBloodPressureInputSchema as schema81 } from "./apps/neonatal-pediatrics/pressao-arterial-na-pediatria-1-a-13-anos/schema";
import { rodwellSepsisInputSchema as schema82 } from "./apps/neonatal-pediatrics/rodwell-sepse-neonatal/schema";
import { abcd2InputSchema as schema83 } from "./apps/neurology-stroke-coma/abcd2-ait/schema";
import { fourInputSchema as schema84 } from "./apps/neurology-stroke-coma/coma-scales/modes/coma-four/schema";
import { gcsInputSchema as schema85 } from "./apps/neurology-stroke-coma/coma-scales/modes/gcs/schema";
import { gcspInputSchema as schema86 } from "./apps/neurology-stroke-coma/coma-scales/modes/glasgow-com-resposta-pupilar/schema";
import { pediatricGcsInputSchema as schema87 } from "./apps/neurology-stroke-coma/coma-scales/modes/glasgow-pediatrica/schema";
import { raimondiComaInputSchema as schema88 } from "./apps/neurology-stroke-coma/coma-scales/modes/raimondi-coma/schema";
import { fisherInputSchema as schema89 } from "./apps/neurology-stroke-coma/fisher-hemorragia-subaracnoide/schema";
import { nihssAssessmentSchema as schema90 } from "./apps/neurology-stroke-coma/nihss/schema";
import { ropeInputSchema as schema91 } from "./apps/neurology-stroke-coma/risco-de-embolia-paradoxal-rope/schema";
import { aspectsInputSchema as schema92 } from "./apps/neurology-stroke-coma/tc-precoce-aspects/schema";
import { bishopInputSchema as schema93 } from "./apps/obstetrics-fetal/bishop-score/schema";
import { fetalBiometryInputSchema as schema94 } from "./apps/obstetrics-fetal/pregnancy-dating-biometry/modes/fetal-biometry/schema";
import { gestCalcInputSchema as schema95 } from "./apps/obstetrics-fetal/pregnancy-dating-biometry/modes/gest-calc/schema";
import { gelfInputSchema as schema96 } from "./apps/oncology-hematology/criterios-gelf-linfoma-folicular/schema";
import { rIssInputSchema as schema97 } from "./apps/oncology-hematology/prognostico-no-mieloma-multiplo-r-iss/schema";
import { masccInputSchema as schema98 } from "./apps/oncology-hematology/risco-de-neutropenia-febril-mascc/schema";
import { transferrinSaturationInputSchema as schema99 } from "./apps/oncology-hematology/saturacao-de-transferrina-ist/schema";
import { tokuhashiInputSchema as schema100 } from "./apps/oncology-hematology/spine-metastasis-prognosis/modes/tokuhashi/schema";
import { tomitaInputSchema as schema101 } from "./apps/oncology-hematology/spine-metastasis-prognosis/modes/tomita/schema";
import { aldreteInputSchema as schema102 } from "./apps/perioperative-anesthesia/aldrete-e-kroulik/schema";
import { rsiDosingInputSchema as schema103 } from "./apps/perioperative-anesthesia/doses-para-sequencia-rapida-de-iot/schema";
import { malignantHyperthermiaInputSchema as schema104 } from "./apps/perioperative-anesthesia/hipertermia-maligna/schema";
import { euroscoreIiInputSchema as schema105 } from "./apps/perioperative-anesthesia/perioperative-cardiac-risk/modes/euroscore-ii-european-system-for-cardiac-operative-risk-evaluation/schema";
import { leeVascInputSchema as schema106 } from "./apps/perioperative-anesthesia/perioperative-cardiac-risk/modes/lee-vasc/schema";
import { leeInputSchema as schema107 } from "./apps/perioperative-anesthesia/perioperative-cardiac-risk/modes/lee/schema";
import { detskyInputSchema as schema108 } from "./apps/perioperative-anesthesia/perioperative-cardiac-risk/modes/risco-cardiaco-de-detsky/schema";
import { goldmanInputSchema as schema109 } from "./apps/perioperative-anesthesia/perioperative-cardiac-risk/modes/risco-cardiaco-de-goldman/schema";
import { benzodiazepineConversionInputSchema as schema110 } from "./apps/pharmacology-dosing-conversions/drug-conversions/modes/conversao-de-benzodiazepinicos/schema";
import { corticosteroidConversionInputSchema as schema111 } from "./apps/pharmacology-dosing-conversions/drug-conversions/modes/conversao-de-corticoides/schema";
import { opioidConversionInputSchema as schema112 } from "./apps/pharmacology-dosing-conversions/drug-conversions/modes/conversao-de-opioides/schema";
import { dropsConversionInputSchema as schema113 } from "./apps/pharmacology-dosing-conversions/infusion-conversions/modes/conversao-de-gotas-min-para-ml-h/schema";
import { infusionConversionInputSchema as schema114 } from "./apps/pharmacology-dosing-conversions/infusion-conversions/modes/conversao-entre-mcg-kg-min-e-ml-h/schema";
import { pediatricMgKgHourInfusionInputSchema as schema115 } from "./apps/pharmacology-dosing-conversions/infusion-conversions/modes/infusao-bi-mg-kg-hour/schema";
import { phenytoinLevelInputSchema as schema116 } from "./apps/pharmacology-dosing-conversions/nivel-serico-total-de-fenitoina/schema";
import { acidBaseElectrolytesInputSchema as schema117 } from "./apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/acid-base-electrolytes/schema";
import { abgInterpreterInputSchema as schema118 } from "./apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/interpretador-de-gasometria-arterial/schema";
import { idealPao2InputSchema as schema119 } from "./apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/pao2-ideal-pela-idade/schema";
import { pao2Fio2InputSchema as schema120 } from "./apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/relacao-pao2-fio2-ards/schema";
import { bicarbonateReplacementInputSchema as schema121 } from "./apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/reposicao-de-bicarbonato/schema";
import { spo2Fio2InputSchema as schema122 } from "./apps/renal-electrolytes-acid-base/acid-base-oxygenation/modes/spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2/schema";
import { urineProteinCreatinineInputSchema as schema123 } from "./apps/renal-electrolytes-acid-base/relacao-proteina-creatinina-urinaria-amostra-isolada/schema";
import { vancomycinAdjustmentInputSchema as schema124 } from "./apps/renal-electrolytes-acid-base/renal-function-and-dosing/modes/ajuste-posologico-da-vancomicina/schema";
import { ckdEpiInputSchema as schema125 } from "./apps/renal-electrolytes-acid-base/renal-function-and-dosing/modes/clearance-de-creatinina-ckd-epi/schema";
import { mdrdInputSchema as schema126 } from "./apps/renal-electrolytes-acid-base/renal-function-and-dosing/modes/clearance-de-creatinina-mdrd/schema";
import { kdigoAkiInputSchema as schema127 } from "./apps/renal-electrolytes-acid-base/renal-function-and-dosing/modes/kdigo-aki/schema";
import { kdigoCkdInputSchema as schema128 } from "./apps/renal-electrolytes-acid-base/renal-function-and-dosing/modes/kdigo-ckd/schema";
import { renalDrugDosingInputSchema as schema129 } from "./apps/renal-electrolytes-acid-base/renal-function-and-dosing/modes/renal-drug-dosing/schema";
import { asthmaControlInputSchema as schema130 } from "./apps/respiratory-oxygenation/classificacao-do-controle-da-asma-gina-2025/schema";
import { goldAbeInputSchema as schema131 } from "./apps/respiratory-oxygenation/gold-abe/schema";
import { lightCriteriaInputSchema as schema132 } from "./apps/respiratory-oxygenation/light-criteria/schema";
import { cpisInputSchema as schema133 } from "./apps/respiratory-oxygenation/pneumonia-severity/modes/cpis-pneumonia-hospitalar/schema";
import { curb65InputSchema as schema134 } from "./apps/respiratory-oxygenation/pneumonia-severity/modes/curb-65/schema";
import { pneumoniaDispositionInputSchema as schema135 } from "./apps/respiratory-oxygenation/pneumonia-severity/modes/pneumonia-disposition/schema";
import { roxInputSchema as schema136 } from "./apps/respiratory-oxygenation/rox-index/schema";
import { das28CrpInputSchema as schema137 } from "./apps/rheumatology-dermatology/das28-rheumatoid-arthritis/modes/das-28-pcr-artrite-reumatoide/schema";
import { das28EsrInputSchema as schema138 } from "./apps/rheumatology-dermatology/das28-rheumatoid-arthritis/modes/das-28-vhs-artrite-reumatoide/schema";
import { scoradInputSchema as schema139 } from "./apps/rheumatology-dermatology/dermatology-severity/modes/gravidade-da-dermatite-atopica-scorad/schema";
import { pasiInputSchema as schema140 } from "./apps/rheumatology-dermatology/dermatology-severity/modes/gravidade-da-psoriase-pasi/schema";
import { aims65InputSchema as schema141 } from "./apps/thrombosis-bleeding/upper-gi-bleeding-risk/modes/aims65/schema";
import { rockallInputSchema as schema142 } from "./apps/thrombosis-bleeding/upper-gi-bleeding-risk/modes/rockall-hda/schema";
import { upperGiBleedInputSchema as schema143 } from "./apps/thrombosis-bleeding/upper-gi-bleeding-risk/modes/upper-gi-bleed/schema";
import { capriniInputSchema as schema144 } from "./apps/thrombosis-bleeding/vte-pe-risk/modes/caprini-risco-de-tvp/schema";
import { pesiInputSchema as schema145 } from "./apps/thrombosis-bleeding/vte-pe-risk/modes/gravidade-do-tep-pesi/schema";
import { khoranaInputSchema as schema146 } from "./apps/thrombosis-bleeding/vte-pe-risk/modes/khorana-risco-de-tev/schema";
import { paduaInputSchema as schema147 } from "./apps/thrombosis-bleeding/vte-pe-risk/modes/padua/schema";
import { simplifiedPesiInputSchema as schema148 } from "./apps/thrombosis-bleeding/vte-pe-risk/modes/pesi-simplificado-gravidade-do-tep/schema";
import { revisedGenevaInputSchema as schema149 } from "./apps/thrombosis-bleeding/vte-pe-risk/modes/revised-geneva/schema";
import { vteDiagnosticInputSchema as schema150 } from "./apps/thrombosis-bleeding/vte-pe-risk/modes/vte-diagnostic/schema";
export const portedSchemas = {
  "crusade-sangramento-pos-iam": schema0,
  "grace-escore-infarto-do-miocardio": schema1,
  "heart-score": schema2,
  "timi-no-iam-com-supra": schema3,
  "timi-no-iam-sem-supra": schema4,
  "chads-vasc": schema5,
  "chads2-escore": schema6,
  "has-bled": schema7,
  "framingham-risco-de-doenca-cardiovascular": schema8,
  "friedewald-ldl-colesterol": schema9,
  "sampson-nih-ldl": schema10,
  "estratificacao-de-morte-subita-na-cardiomiopatia-hipertrofica-hcm-risk": schema11,
  "graduacao-na-angina-de-peito-ccs": schema12,
  "classificacao-funcional-nyha": schema13,
  "maggic-insuficiencia-cardiaca": schema14,
  "risco-de-mortalidade-na-ic-gwtg": schema15,
  "pressao-arterial-media-pam": schema16,
  qtc: schema17,
  "risco-de-arritmia-ventricular": schema18,
  "apache-ii": schema19,
  "candida-escore": schema20,
  "ciwa-ar": schema21,
  "nacional-para-alerta-precoce-2-news-2": schema22,
  "saps-ii-gravidade-em-cti": schema23,
  "cam-icu-delirium": schema24,
  "ramsay-sedacao": schema25,
  "rass-agitacao-sedacao": schema26,
  "sas-agitacao-sedacao": schema27,
  "sevilla-candidemia": schema28,
  "sic-sepsis-induced-coagulopathy": schema29,
  sofa: schema30,
  "alvarado-apendicite": schema31,
  "appendicitis-risk": schema32,
  "iss-gravidade-no-trauma": schema33,
  "parkland-queimadura": schema34,
  "san-francisco-sincope": schema35,
  "sore-throat": schema36,
  "tash-risco-de-transfusao-macica": schema37,
  "trauma-imaging-rules": schema38,
  "pecarn-head-trauma": schema39,
  "deficit-de-ferro-corporal": schema40,
  "glicemia-media-estimada-pela-hba1c": schema41,
  "gravidade-da-cetoacidose-diabetica": schema42,
  "imc-e-superficie-corporal": schema43,
  "testosterona-livre-e-biodisponivel": schema44,
  "volemia-estimada": schema45,
  "braden-scale": schema46,
  "barthel-index": schema47,
  "katz-adl": schema48,
  lawton: schema49,
  "performance-ecog": schema50,
  "performance-karnofsky-kps": schema51,
  "prognostico-paliativo-pap": schema52,
  "prognostico-paliativo-ppi": schema53,
  "bisap-mortalidade-de-pancreatite": schema54,
  "ranson-pancreatite": schema55,
  "maddrey-hepatopatia-alcoolica": schema56,
  "modelo-de-risco-de-lille": schema57,
  "atividade-da-doenca-de-crohn-cdai": schema58,
  "gravidade-endoscopica-da-colite-ulcerativa-uceis": schema59,
  "harvey-bradshaw-para-doenca-de-crohn": schema60,
  "mayo-completo-para-ucu": schema61,
  "child-pugh-cirrose": schema62,
  "gradiente-de-abumina-soro-ascite-gasa": schema63,
  "meld-meld-na-cirrose": schema64,
  "fib-4": schema65,
  "fibrose-da-doenca-hepatica-gordurosa-nao-alcoolica": schema66,
  "audit-c": schema67,
  cage: schema68,
  "carga-tabagica": schema69,
  "gad-7": schema70,
  "phq-9": schema71,
  "teste-de-fagerstrom": schema72,
  "apgar-score": schema73,
  "bmi-universal": schema74,
  "idade-gestacional-por-capurro-somatico": schema75,
  "ig-por-capurro-neurologico": schema76,
  "new-ballard-score": schema77,
  "neonatal-bilirubin": schema78,
  "pediatric-fluids": schema79,
  "tamanho-de-tot-em-pediatria": schema80,
  "pressao-arterial-na-pediatria-1-a-13-anos": schema81,
  "rodwell-sepse-neonatal": schema82,
  "abcd2-ait": schema83,
  "coma-four": schema84,
  gcs: schema85,
  "glasgow-com-resposta-pupilar": schema86,
  "glasgow-pediatrica": schema87,
  "raimondi-coma": schema88,
  "fisher-hemorragia-subaracnoide": schema89,
  nihss: schema90,
  "risco-de-embolia-paradoxal-rope": schema91,
  "tc-precoce-aspects": schema92,
  "bishop-score": schema93,
  "fetal-biometry": schema94,
  "gest-calc": schema95,
  "criterios-gelf-linfoma-folicular": schema96,
  "prognostico-no-mieloma-multiplo-r-iss": schema97,
  "risco-de-neutropenia-febril-mascc": schema98,
  "saturacao-de-transferrina-ist": schema99,
  tokuhashi: schema100,
  tomita: schema101,
  "aldrete-e-kroulik": schema102,
  "doses-para-sequencia-rapida-de-iot": schema103,
  "hipertermia-maligna": schema104,
  "euroscore-ii-european-system-for-cardiac-operative-risk-evaluation": schema105,
  "lee-vasc": schema106,
  lee: schema107,
  "risco-cardiaco-de-detsky": schema108,
  "risco-cardiaco-de-goldman": schema109,
  "conversao-de-benzodiazepinicos": schema110,
  "conversao-de-corticoides": schema111,
  "conversao-de-opioides": schema112,
  "conversao-de-gotas-min-para-ml-h": schema113,
  "conversao-entre-mcg-kg-min-e-ml-h": schema114,
  "infusao-bi-mg-kg-hour": schema115,
  "nivel-serico-total-de-fenitoina": schema116,
  "acid-base-electrolytes": schema117,
  "interpretador-de-gasometria-arterial": schema118,
  "pao2-ideal-pela-idade": schema119,
  "relacao-pao2-fio2-ards": schema120,
  "reposicao-de-bicarbonato": schema121,
  "spo2-fio2-e-equivalencia-com-a-relacao-pao2-fio2": schema122,
  "relacao-proteina-creatinina-urinaria-amostra-isolada": schema123,
  "ajuste-posologico-da-vancomicina": schema124,
  "clearance-de-creatinina-ckd-epi": schema125,
  "clearance-de-creatinina-mdrd": schema126,
  "kdigo-aki": schema127,
  "kdigo-ckd": schema128,
  "renal-drug-dosing": schema129,
  "classificacao-do-controle-da-asma-gina-2025": schema130,
  "gold-abe": schema131,
  "light-criteria": schema132,
  "cpis-pneumonia-hospitalar": schema133,
  "curb-65": schema134,
  "pneumonia-disposition": schema135,
  "rox-index": schema136,
  "das-28-pcr-artrite-reumatoide": schema137,
  "das-28-vhs-artrite-reumatoide": schema138,
  "gravidade-da-dermatite-atopica-scorad": schema139,
  "gravidade-da-psoriase-pasi": schema140,
  aims65: schema141,
  "rockall-hda": schema142,
  "upper-gi-bleed": schema143,
  "caprini-risco-de-tvp": schema144,
  "gravidade-do-tep-pesi": schema145,
  "khorana-risco-de-tev": schema146,
  padua: schema147,
  "pesi-simplificado-gravidade-do-tep": schema148,
  "revised-geneva": schema149,
  "vte-diagnostic": schema150,
};
