import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "interpretador-de-gasometria-arterial",
  name: "Interpretador de gasometria arterial",
  category: "renal-electrolytes-acid-base",
  description: "Interpretação ácido-base arterial em adultos, compensação esperada e ânion gap",
  version: "2.0.2",
  references: [
    "Albert MS, Dell RB, Winters RW. Quantitative displacement of acid-base equilibrium in metabolic acidosis. Ann Intern Med. 1967;66:312-322. doi:10.7326/0003-4819-66-2-312.",
    "Brackett NC Jr, Cohen JJ, Schwartz WB. Carbon dioxide titration curve of normal man. N Engl J Med. 1965;272:6-12. doi:10.1056/NEJM196501072720102.",
    "Brackett NC Jr, Wingo CF, Muren O, Solano JT. Acid-base response to chronic hypercapnia in man. N Engl J Med. 1969;280:124-130. doi:10.1056/NEJM196901162800302.",
    "Arbus GS, Hebert LA, Levesque PR, et al. Characterization and clinical application of the significance band for acute respiratory alkalosis. N Engl J Med. 1969;280:117-123. doi:10.1056/NEJM196901162800301.",
    "Krapf R, Beeler I, Hertner D, Hulter HN. Chronic respiratory alkalosis. N Engl J Med. 1991;324:1394-1401. doi:10.1056/NEJM199105163242003.",
    "Javaheri S, Shore NS, Rose B, Kazemi H. Compensatory hypoventilation in metabolic alkalosis. Chest. 1982;81:296-301. doi:10.1378/chest.81.3.296.",
    "Figge J, Jabor A, Kazda A, Fencl V. Anion gap and hypoalbuminemia. Crit Care Med. 1998;26:1807-1810. PMID:9824071.",
    "EBSERH/HUWC-UFC. Protocolo de insuficiência respiratória aguda. PRO.URES-HUWC.003, versão 3, 2025. https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-nordeste/ch-ufc/acesso-a-informacao/protocolos-e-pops/hospital-universitario-walter-cantidio/protocolos/unidade-do-sistema-respiratorio/pro-ures-003-insuficiencia-respiratoria-aguda.pdf",
    "American Thoracic Society. Interpretation of Arterial Blood Gases. https://www.thoracic.org/professionals/clinical-resources/critical-care/clinical-education/abgs.php",
    "Merck Manual Professional Edition. Primary Changes and Compensations in Simple Acid-Base Disorders. 2026.",
    "Berend K, de Vries APJ, Gans ROB. Physiological approach to assessment of acid-base disturbances. N Engl J Med. 2014;371:1434-1445. doi:10.1056/NEJMra1003327.",
  ],
  tags: [
    "fórmula de Winter",
    "compensação na acidose metabólica",
    "gasometria arterial",
    "abg",
    "acidose",
    "alcalose",
    "winter",
    "ânion gap",
    "anion gap",
    "whitebook",
  ],
};
