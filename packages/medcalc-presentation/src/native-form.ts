import { COMPONENTS, TIME_MINUTE_OPTIONS } from "./instruments/apgar-score";
import {
  STATION_OPTIONS,
  CONSISTENCY_OPTIONS,
  POSITION_OPTIONS,
  LIMITATIONS as bishopLimitations,
} from "./instruments/bishop-score";
import { GCS_GROUPS } from "./instruments/gcs";
import { NIHSS_SECTIONS } from "./instruments/nihss";
import { RISK_FACTOR_ITEMS, AGE_GROUP_OPTIONS, SEX_OPTIONS } from "./instruments/chads-vasc";
import { GROUPED_ITEMS } from "./instruments/has-bled";
import {
  SCORE_GROUPS,
  LIMITATIONS as heartLimitations,
  CURRENT_GUIDELINE_NOTE,
} from "./instruments/heart-score";
import { ROCKALL_OPTIONS } from "./instruments/rockall-hda";
import {
  PEDIATRIC_GCS_EYE_OPTIONS,
  PEDIATRIC_GCS_OPTIONS_BY_AGE,
} from "./instruments/glasgow-pediatrica";
import { VTE_CHECK_FIELDS } from "./instruments/vte-diagnostic";
import { TRAUMA_CHECKS, clinicalFindingFields } from "./instruments/trauma-imaging-rules";
import {
  PROTOCOL_LABELS,
  MEASURE_TYPE_LABELS,
  AAP_RISK_FACTOR_LABELS,
  SBP_TERM_FACTORS,
  SBP_PRETERM_FACTORS,
} from "./instruments/neonatal-bilirubin";
import { FETAL_PFE_COPY_LIMITATION } from "./instruments/fetal-biometry";

type Scalar = string | number | boolean | null;
type Option = { readonly value: Scalar; readonly label: string; readonly detail?: string };
type FieldHint = {
  readonly name: string;
  readonly label: string;
  readonly helper?: string;
  readonly section?: string;
  readonly mode?: string;
  readonly options?: readonly { value: string; label: string }[];
  readonly scale?: readonly Option[];
};

const traumaSections = {
  applicability: "Aplicabilidade",
  criterion: "Critérios",
  exclusion: "Exclusões",
} as const;
const traumaHints = Object.entries(clinicalFindingFields).flatMap(([mode, fields]) => {
  const checks = Object.entries(TRAUMA_CHECKS).find(([id]) => id === mode)?.[1] ?? [];
  return Object.entries(fields).flatMap(([name, field]) => {
    const check = checks.find((item) => item.field === field);
    if (!check) return [];
    return [
      {
        name,
        mode,
        label: check.label,
        section: traumaSections[check.kind],
        ...("description" in check && check.description ? { helper: check.description } : {}),
      },
    ];
  });
});

const heartTitles = {
  history: "H — História clínica",
  ecg: "E — ECG",
  age: "A — Idade",
  riskFactors: "R — Fatores de risco",
  troponin: "T — Troponina",
} as const;

const rockallLabels = {
  age: "Idade",
  shock: "Choque",
  comorbidity: "Comorbidades",
  diagnosis: "Diagnóstico endoscópico",
  stigmata: "Estigmas de sangramento",
} as const;

function group(section: string, fields: Readonly<Record<string, string>>): FieldHint[] {
  return Object.entries(fields).map(([name, label]) => ({ name, label, section }));
}

export const specializedFieldHints: Readonly<Record<string, readonly FieldHint[]>> = {
  "apgar-score": [
    {
      name: "timeMinute",
      label: "Minuto de vida",
      section: "Momento da avaliação",
      options: TIME_MINUTE_OPTIONS,
    },
    ...COMPONENTS.map(({ key, title, options }) => ({
      name: key,
      label: title,
      section: title,
      scale: options,
    })),
  ],
  "bishop-score": [
    { name: "dilationCm", label: "Dilatação (cm)", section: "Exame cervical" },
    { name: "effacementPercent", label: "Apagamento (%)", section: "Exame cervical" },
    { name: "station", label: "Estação fetal", section: "Exame cervical", scale: STATION_OPTIONS },
    {
      name: "consistency",
      label: "Consistência cervical",
      section: "Exame cervical",
      scale: CONSISTENCY_OPTIONS,
    },
    {
      name: "position",
      label: "Posição cervical",
      section: "Exame cervical",
      scale: POSITION_OPTIONS,
    },
  ],
  gcs: GCS_GROUPS.map(({ field, title, subtitle, options }) => ({
    name: field,
    label: title,
    section: title,
    helper: subtitle,
    scale: options.map(({ value, label, shortLabel }) => ({
      value,
      label: `${shortLabel} · ${label}`,
    })),
  })),
  "glasgow-pediatrica": [
    { name: "ageMonths", label: "Idade (meses completos)", section: "Idade e desenvolvimento" },
    {
      name: "eye",
      label: "Abertura ocular",
      section: "Respostas",
      scale: PEDIATRIC_GCS_EYE_OPTIONS,
    },
    {
      name: "verbal",
      label: "Resposta verbal",
      section: "Respostas",
      scale: PEDIATRIC_GCS_OPTIONS_BY_AGE.infant.verbal,
    },
    {
      name: "motor",
      label: "Resposta motora",
      section: "Respostas",
      scale: PEDIATRIC_GCS_OPTIONS_BY_AGE.infant.motor,
    },
  ],
  nihss: [
    ...NIHSS_SECTIONS.flatMap(({ title, items }) =>
      items.map(({ id, label, options }) => ({ name: id, label, section: title, scale: options })),
    ),
    {
      name: "untestableJustification",
      label: "Justificativa de itens não testáveis",
      section: "Documentação",
    },
  ],
  "chads-vasc": [
    { name: "ageGroup", label: "Faixa etária", section: "Perfil", scale: AGE_GROUP_OPTIONS },
    { name: "sex", label: "Sexo", section: "Perfil", scale: SEX_OPTIONS },
    ...RISK_FACTOR_ITEMS.map(({ key, label, detail }) => ({
      name: key,
      label,
      helper: detail,
      section: "Fatores de risco",
    })),
  ],
  "has-bled": GROUPED_ITEMS.flatMap(({ title, items }) =>
    items.map(({ key, label, detail }) => ({ name: key, label, helper: detail, section: title })),
  ),
  "heart-score": SCORE_GROUPS.map(({ key, subtitle }) => ({
    name: key,
    label: heartTitles[key],
    section: heartTitles[key],
    helper: subtitle,
  })),
  "rockall-hda": [
    { name: "isAdult", label: "Paciente adulto?", section: "Aplicabilidade" },
    ...Object.entries(ROCKALL_OPTIONS).map(([name, scale]) => ({
      name,
      label: Object.entries(rockallLabels).find(([key]) => key === name)?.[1] ?? name,
      section: name === "diagnosis" || name === "stigmata" ? "Endoscopia" : "Critérios clínicos",
      scale,
    })),
  ],
  "vte-diagnostic": Object.entries(VTE_CHECK_FIELDS).flatMap(([mode, fields]) =>
    fields.map(([name, label]) => ({ name, label, mode, section: "Critérios clínicos" })),
  ),
  "trauma-imaging-rules": traumaHints,
  "upper-gi-bleed": [
    ...group("Perfil e exame", {
      ageYears: "Idade (anos)",
      sex: "Sexo",
      systolicBloodPressure: "Pressão sistólica",
      pulse: "Pulso",
    }),
    ...group("Laboratório", { bun: "Ureia / BUN", hemoglobin: "Hemoglobina" }),
    ...group("História clínica", {
      melena: "Melena",
      syncope: "Síncope",
      hepaticDisease: "Doença hepática",
      cardiacFailure: "Insuficiência cardíaca",
    }),
  ],
  qtc: [
    ...group("Contexto clínico", {
      ageYears: "Idade (anos)",
      sex: "Sexo",
      rhythmContext: "Ritmo cardíaco",
    }),
    ...group("Medidas do ECG", {
      qtMs: "QT (ms)",
      qrsDurationMs: "QRS (ms)",
      heartRate: "Frequência cardíaca (bpm)",
      rrMs: "RR (ms)",
    }),
  ],
  "gest-calc": [
    ...group("Datação obstétrica", {
      dumDate: "Data da última menstruação",
      usgDate: "Data da ultrassonografia",
      usgWeeks: "Semanas pela ultrassonografia",
      usgDays: "Dias pela ultrassonografia",
      manualWeeks: "Semanas informadas",
      manualDays: "Dias informados",
      isFirstUltrasound: "Primeira ultrassonografia?",
      referenceDate: "Data de referência",
    }),
    ...group("Projeção", { projectionDate: "Data da projeção" }),
  ],
  "curb-65": [
    ...group("Critérios clínicos", {
      ageYears: "Idade (anos)",
      confusion: "Confusão mental",
      respiratoryRate: "Frequência respiratória",
      systolicBloodPressure: "Pressão sistólica",
      diastolicBloodPressure: "Pressão diastólica",
    }),
    ...group("Laboratório", { urea: "Ureia" }),
  ],
  "fetal-biometry": [
    ...group("Idade gestacional", { gaWeeks: "Semanas completas", gaDays: "Dias adicionais" }),
    ...group("Biometria", { measurements: "Medidas biométricas" }),
  ],
  "pneumonia-disposition": [
    ...group("Perfil", {
      ageYears: "Idade (anos)",
      sex: "Sexo",
      nursingHomeResident: "Residente em instituição de longa permanência",
    }),
    ...group("Comorbidades", {
      neoplasticDisease: "Neoplasia",
      liverDisease: "Doença hepática",
      congestiveHeartFailure: "Insuficiência cardíaca",
      cerebrovascularDisease: "Doença cerebrovascular",
      renalDisease: "Doença renal",
    }),
    ...group("Exame clínico", {
      alteredMentalStatus: "Alteração do estado mental",
      respiratoryRate: "Frequência respiratória",
      systolicBloodPressure: "Pressão sistólica",
      temperatureC: "Temperatura (°C)",
      pulse: "Pulso",
      pleuralEffusion: "Derrame pleural",
    }),
    ...group("Laboratório e oxigenação", {
      arterialPh: "pH arterial",
      bun: "Ureia / BUN",
      sodium: "Sódio",
      glucose: "Glicemia",
      hematocrit: "Hematócrito",
      oxygenation: "Oxigenação",
    }),
  ],
  sofa: [
    ...group("Disfunção orgânica", {
      respiratory: "Respiratório",
      coagulation: "Coagulação",
      hepatic: "Hepático",
      cardiovascular: "Cardiovascular",
      neurologic: "Neurológico",
      renal: "Renal",
    }),
    ...group("Critérios do qSOFA", {
      alteredMentalStatus: "Alteração do estado mental",
      respiratoryRateGte22: "Frequência respiratória ≥ 22/min",
      systolicBloodPressureLte100: "Pressão sistólica ≤ 100 mmHg",
      glasgow: "Escala de Glasgow",
      respiratoryRate: "Frequência respiratória",
      systolicBloodPressure: "Pressão sistólica",
    }),
  ],
  "renal-drug-dosing": [
    ...group("Perfil", {
      ageYears: "Idade (anos)",
      sex: "Sexo",
      heightCm: "Altura (cm)",
      weightKg: "Peso (kg)",
    }),
    ...group("Função renal", {
      serumCreatinineMgDl: "Creatinina sérica (mg/dL)",
      indexedEgfr: "TFGe indexada",
    }),
    ...group("Aplicabilidade", {
      isPregnant: "Gestação",
      hasUnstableCreatinine: "Creatinina instável",
      isReceivingKidneyReplacementTherapy: "Terapia renal substitutiva em curso",
    }),
  ],
  "bmi-universal": [
    ...group("Perfil", {
      sex: "Sexo",
      ageMonths: "Idade (meses)",
      population: "População de referência",
      birthDate: "Nascimento",
      referenceDate: "Data de referência",
    }),
    ...group("Antropometria", {
      weightKg: "Peso (kg)",
      heightCm: "Altura / comprimento (cm)",
      headCircumferenceCm: "Perímetro cefálico (cm)",
      gestationalAgeWeeks: "Idade gestacional (semanas)",
      prepregnancyWeightKg: "Peso pré-gestacional (kg)",
    }),
    ...group("Curvas", { chartType: "Tipo de curva", displayMode: "Visualização" }),
  ],
  "pediatric-fluids": [
    ...group("Perfil e risco", {
      ageMonths: "Idade (meses)",
      weightKg: "Peso (kg)",
      highRiskContext: "Contexto de alto risco",
    }),
    ...group("Fluidos", {
      bolusMlPerKg: "Bolus (mL/kg)",
      dehydrationPercent: "Desidratação estimada (%)",
    }),
  ],
  "neonatal-bilirubin": [
    ...Object.entries(AAP_RISK_FACTOR_LABELS).map(([name, label]) => ({
      name,
      label,
      mode: "aap",
      section: "Fatores de neurotoxicidade",
    })),
    ...[...SBP_TERM_FACTORS, ...SBP_PRETERM_FACTORS].map(([name, label]) => ({
      name,
      label,
      mode: "sbp",
      section: "Fatores agravantes",
    })),
    ...group("Perfil neonatal", {
      ga: "Idade gestacional",
      ageHours: "Idade pós-natal (horas)",
      birthGestationalDays: "Dias gestacionais adicionais",
      birthWeightGrams: "Peso ao nascer (g)",
      cohortConfirmed: "Primeira BST pré-alta e critérios da coorte confirmados?",
    }),
    ...group("Bilirrubina e tratamento", {
      bilirubinTotal: "Bilirrubina total",
      isUnderPhototherapy: "Fototerapia em curso",
      risingOnPhototherapy: "Bilirrubina em ascensão durante a fototerapia",
      risk: "Fatores de risco",
    }),
    {
      name: "protocol",
      label: "Protocolo",
      scale: Object.entries(PROTOCOL_LABELS).map(([value, label]) => ({ value, label })),
    },
    {
      name: "measureType",
      label: "Método de medida",
      scale: Object.entries(MEASURE_TYPE_LABELS).map(([value, label]) => ({ value, label })),
    },
  ],
};

export const specializedLimitations: Readonly<Record<string, readonly string[]>> = {
  "bishop-score": bishopLimitations,
  "heart-score": [...heartLimitations, CURRENT_GUIDELINE_NOTE],
  "fetal-biometry": [FETAL_PFE_COPY_LIMITATION],
};
