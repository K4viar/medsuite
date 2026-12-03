import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "doses-para-sequencia-rapida-de-iot",
  name: "Doses para sequência rápida de IOT",
  category: "perioperative-anesthesia",
  description: "Suporte não prescritivo de doses IV adultas para indução e bloqueio na RSI",
  version: "2.3.0",
  references: [
    "AMIB/SBPT. Orientações Práticas de Ventilação Mecânica (edição revisada/unificada publicada no portal em 2024; cap. C.7–C.8, tabela 2 de RSI e tabela geral de BNM). https://d1xe7tfg0uwul9.cloudfront.net/amib-portal/wp-content/uploads/2024/09/18120131/Orientacoes-Praticas-de-Ventilacao-Mecanica-Interativo-SET-17.pdf",
    "Ministério da Saúde. Orientações sobre intubação orotraqueal em pacientes com COVID-19 (página atualizada em 31 jan 2025; contexto pandêmico, doses adultas). https://www.gov.br/saude/pt-br/assuntos/saude-de-a-a-z/c/covid-19/publicacoes-tecnicas/recomendacoes/orientacoes-sobre-intubacao-orotraqueal-em-pacientes-com-covid-19",
    "Acquisto NM, et al. SCCM clinical practice guidelines for RSI in critically ill adults. Crit Care Med. 2023;51(10):1411-1430. https://www.sccm.org/clinical-resources/guidelines/guidelines/guidelines-rapid-sequence-intubation",
    "DailyMed/FDA. Rocuronium bromide injection prescribing information (rev. Feb 2024): RSI 0,6–1,2 mg/kg IV; contraindicação por hipersensibilidade e necessidade de ventilação/antagonista disponíveis. https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=ad34ecc7-ff1f-4ee5-a235-e453873d0313",
    "DailyMed/FDA. Etomidate injection prescribing information (adult usual 0,3 mg/kg IV; individualized 0,2–0,6 mg/kg). https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=f38fad46-f2dd-4692-a2a9-a13d0a717bf8",
    "DailyMed/FDA. Succinylcholine chloride injection prescribing information (contraindicações e risco de hipercalemia/hipertermia maligna). https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=cb5b3361-9099-4a12-b545-f1e50b0781dd",
    "DailyMed/FDA. Propofol injectable emulsion prescribing information (indução adulta 2–2,5 mg/kg em ASA I/II; 1–1,5 mg/kg em idosos/debilitados/ASA III–IV, titulado à resposta). https://dailymed.nlm.nih.gov/dailymed/lookup.cfm?setid=99af9e0a-c268-84ca-e053-2a95a90a0a3e",
    "DailyMed/FDA. Ketamine hydrochloride injection prescribing information (dose IV individualizada; contraindicação quando elevação importante da pressão for perigosa). https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=bb912318-2e22-4469-b0a2-774803ee1bb8",
  ],
  tags: [
    "adulto",
    "iot",
    "rsi",
    "sequência rápida",
    "intubação",
    "indução",
    "bloqueio neuromuscular",
    "etomidato",
    "cetamina",
    "propofol",
    "rocurônio",
    "succinilcolina",
    "dose iv",
  ],
};
