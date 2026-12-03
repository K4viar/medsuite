export function normalizeMedicationSafetyText(value: string): string {
  return value
    .normalize("NFD")
    .replace(/\p{M}/gu, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/gu, " ")
    .trim();
}

const internationalDrugNames = new Map(
  Object.entries({
    nitroglycerin: "nitroglicerina",
    nitroglycerine: "nitroglicerina",
    heparin: "heparina",
    enoxaparin: "enoxaparina",
    warfarin: "varfarina",
    apixaban: "apixabana",
    rivaroxaban: "rivaroxabana",
    dabigatran: "dabigatrana",
    edoxaban: "edoxabana",
    ibuprofen: "ibuprofeno",
    diclofenac: "diclofenaco",
    naproxen: "naproxeno",
    ketorolac: "cetorolaco",
    aspirin: "aspirina",
    metformin: "metformina",
    amiodarone: "amiodarona",
    ondansetron: "ondansetrona",
    erythromycin: "eritromicina",
    azithromycin: "azitromicina",
    clarithromycin: "claritromicina",
    tizanidine: "tizanidina",
    ciprofloxacin: "ciprofloxacino",
    levofloxacin: "levofloxacino",
    moxifloxacin: "moxifloxacino",
    ketoconazole: "cetoconazol",
    itraconazole: "itraconazol",
    fluconazole: "fluconazol",
    miconazole: "miconazol",
    voriconazole: "voriconazol",
    posaconazole: "posaconazol",
    spironolactone: "espironolactona",
    losartan: "losartana",
    valsartan: "valsartana",
    hydrochlorothiazide: "hidroclorotiazida",
    furosemide: "furosemida",
    amoxicillin: "amoxicilina",
    ampicillin: "ampicilina",
    penicillin: "penicilina",
    penicillins: "penicilinas",
    cephalexin: "cefalexina",
    ceftriaxone: "ceftriaxona",
    cephalosporins: "cefalosporinas",
    topical: "topico",
    cream: "creme",
    ointment: "pomada",
  }),
);

export function normalizeDrugName(value: string): string {
  return normalizeMedicationSafetyText(value).replace(
    /[a-z]+/gu,
    (word) => internationalDrugNames.get(word) ?? word,
  );
}

function containsPhrase(text: string, phrase: string): boolean {
  return ` ${text} `.includes(` ${phrase} `);
}

export const groups = {
  penicilina: [
    "penicilinas",
    "amoxicilina",
    "ampicilina",
    "benzilpenicilina",
    "penicilina g",
    "oxacilina",
    "piperacilina",
  ],

  cefalosporina: [
    "cefalosporinas",
    "cefalexina",
    "cefadroxila",
    "cefazolina",
    "ceftriaxona",
    "cefuroxima",
    "cefaclor",
    "cefepima",
  ],

  betalactamico: [
    "betalactamicos",
    "beta lactamico",
    "beta lactamicos",
    "beta lactam",
    "beta lactams",
  ],

  aine: [
    "aines",
    "anti inflamatorio nao esteroidal",
    "anti inflamatorios nao esteroidais",
    "nsaid",
    "nsaids",
    "ibuprofeno",
    "diclofenaco",
    "naproxeno",
    "cetoprofeno",
    "cetorolaco",
    "etodolaco",
    "indometacina",
    "meloxicam",
    "piroxicam",
    "nimesulida",
    "celecoxibe",
    "etoricoxibe",
    "acido acetilsalicilico",
    "aas",
    "aspirina",
  ],

  pirazolona: ["pirazolonas", "dipirona", "metamizol"],
  bra: [
    "bras",
    "arb",
    "aras",
    "bloqueador do receptor de angiotensina",
    "antagonista do receptor da angiotensina",
    "losartana",
    "valsartana",
    "candesartana",
    "olmesartana",
    "irbesartana",
    "telmisartana",
  ],

  ieca: [
    "iecas",
    "acei",
    "inibidor da eca",
    "enalapril",
    "captopril",
    "lisinopril",
    "ramipril",
    "perindopril",
    "benazepril",
  ],

  anticoagulante: [
    "anticoagulantes",
    "doac",
    "anticoagulante oral",
    "anticoagulante oral direto",
    "apixabana",
    "rivaroxabana",
    "edoxabana",
    "dabigatrana",
    "varfarina",
    "heparina",
    "enoxaparina",
    "fondaparinux",
    "eliquis",
    "xarelto",
    "pradaxa",
    "marevan",
    "clexane",
    "lixiana",
    "savaysa",
  ],

  fluoroquinolona: [
    "fluoroquinolonas",
    "quinolona",
    "quinolonas",
    "ciprofloxacino",
    "levofloxacino",
    "moxifloxacino",
    "norfloxacino",
    "ofloxacino",
  ],

  macrolideo: ["macrolideos", "azitromicina", "claritromicina", "eritromicina"],
  benzodiazepinico: [
    "benzodiazepinicos",
    "diazepam",
    "clonazepam",
    "alprazolam",
    "lorazepam",
    "bromazepam",
    "midazolam",
    "clobazam",
    "oxazepam",
    "nitrazepam",
    "flurazepam",
    "rivotril",
    "valium",
  ],
  antiagregante: [
    "antiagregantes",
    "antiplaquetario",
    "acido acetilsalicilico",
    "aas",
    "aspirina",
    "clopidogrel",
    "ticagrelor",
    "prasugrel",
    "ticlopidina",
    "dipiridamol",
    "cilostazol",
  ],
  diuretico: [
    "diureticos",
    "espironolactona",
    "eplerenona",
    "furosemida",
    "bumetanida",
    "hidroclorotiazida",
    "clortalidona",
    "indapamida",
    "torsemida",
    "amilorida",
  ],
  nitrato: [
    "nitroglicerina",
    "glyceryl trinitrate",
    "trinitrato de glicerila",
    "isosorbide mononitrate",
    "isosorbide dinitrate",
    "mononitrato de isossorbida",
    "dinitrato de isossorbida",
    "mononitrato de isosorbida",
    "dinitrato de isosorbida",
    "isordil",
    "monocordil",
  ],
  pde5: [
    "sildenafila",
    "sildenafil",
    "tadalafila",
    "tadalafil",
    "vardenafila",
    "vardenafil",
    "avanafil",
    "avanafila",
    "viagra",
    "cialis",
    "revatio",
  ],
  qt: [
    "amiodarona",
    "cordarone",
    "haloperidol",
    "haldol",
    "ondansetrona",
    "vonau",
    "zofran",
    "azitromicina",
    "claritromicina",
    "eritromicina",
    "moxifloxacino",
    "levofloxacino",
    "ciprofloxacino",
  ],
  biguanida: ["biguanidas", "metformina", "glifage"],
  "corticoide sistemico": [
    "prednisona",
    "prednisolona",
    "dexametasona",
    "metilprednisolona",
    "hidrocortisona",
  ],

  "inibidor da bomba de protons": [
    "ibp",
    "omeprazol",
    "esomeprazol",
    "pantoprazol",
    "lansoprazol",
    "rabeprazol",
    "dexlansoprazol",
  ],
} satisfies Record<string, readonly string[]>;

const ingredientAliases: Readonly<Record<string, readonly string[]>> = {
  amoxicilina: ["amoxil"],
  ciprofloxacino: ["cipro", "ciprofloxacina"],
  tizanidina: ["zanaflex", "sirdalud"],
  paracetamol: ["acetaminofeno", "acetaminophen", "tylenol"],
  dipirona: ["metamizol", "novalgina"],
  ibuprofeno: ["advil", "alivium"],
  metformina: ["glifage"],
  losartana: ["cozaar"],
  nitroglicerina: ["nitrostat", "tridil"],
  vardenafila: ["levitra"],
  apixabana: ["eliquis"],
  salbutamol: ["aerolin", "albuterol"],
  ondansetrona: ["vonau"],
  "fosfomicina trometamol": ["fosfomicina", "monuril"],
};

export function matchesDrugNames(values: readonly string[], names: readonly string[]): boolean {
  return names.some((name) =>
    [name, ...(ingredientAliases[name] ?? [])].some((alias) =>
      values.some((value) => containsPhrase(value, alias)),
    ),
  );
}

export function groupMatches(values: readonly string[], group: string): boolean {
  if (!group) return false;
  const aliases: Readonly<Record<string, readonly string[]>> = groups;
  return matchesDrugNames(values, [group, ...(aliases[group] ?? [])]);
}

const knownIngredients = Object.keys(ingredientAliases);
export function sharedIngredient(proposed: readonly string[], allergens: readonly string[]) {
  return (
    knownIngredients.some(
      (name) => matchesDrugNames(proposed, [name]) && matchesDrugNames(allergens, [name]),
    ) ||
    allergens.some((name) => name && matchesDrugNames(proposed, [name])) ||
    proposed.some((name) => name && matchesDrugNames(allergens, [name]))
  );
}
