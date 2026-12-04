# Saturação de transferrina

Whitebook coverage: `Índice de Saturação de Transferrina (IST)`.

Last reviewed: 2026-08-01.

## Escopo

Este módulo calcula apenas a relação laboratorial entre ferro sérico e CTLF/TIBC. Ele não recebe idade, sexo, gestação, ferritina, hemograma, inflamação, estágio/modalidade de doença renal crônica, transfusão ou ferro recente. Portanto, não aplica intervalos pediátricos, intervalos específicos de sexo/gestação, critérios de deficiência em DRC ou decisões de tratamento. O resultado é uma medida calculada com uma faixa contextual, não um diagnóstico.

## Fórmula, unidades e validação

Quando ferro sérico e CTLF/TIBC são informados na mesma unidade de concentração de massa (neste formulário, `µg/dL`), a fórmula é:

```text
IST (%) = ferro sérico / CTLF (TIBC) × 100
```

Essa é a fórmula publicada pelo [Mayo Clinic Laboratories](https://www.mayocliniclabs.com/test-catalog/overview/621385). A unidade cancela; misturar `µg/dL` com `µmol/L` sem conversão produz resultado inválido. O formulário aceita ferro sérico finito de `0` a `1000 µg/dL` e CTLF/TIBC finita de `1` a `2000 µg/dL`. CTLF/TIBC igual a zero ou ausente é rejeitada para evitar divisão por zero.

O cálculo não trunca relações acima de 100%. Embora não representem saturação fisiológica simples da transferrina, elas podem surgir quando ferro e CTLF/TIBC vêm de métodos diferentes, após ferro recente, por interferência/amostra inadequada ou em estados extremos de sobrecarga. Nessa situação, a UI mantém o resultado matemático e exige conferência de unidades, método e laudo; ela não o converte em diagnóstico.

O cálculo mantém a razão não arredondada para classificar a faixa e arredonda somente o valor exibido para uma casa decimal. Assim, um valor real logo abaixo de 20% ou 45% não muda de categoria apenas por aparecer como `20,0%` ou `45,0%`.

## Cortes dependentes do contexto

Não existe um único corte universal para todos os pacientes ou laboratórios:

- **População geral / laboratório:** o Mayo informa intervalo de referência de `14–50%` e descreve `<16%` como corte geralmente usado para rastrear deficiência. O [ARUP 0020420](https://ltd.aruplab.com/Tests/Pub/0020420) informa `20–50%` para seu método. O intervalo do laboratório que realizou o exame prevalece.
- **Inflamação:** o Mayo descreve `20%` como limiar que pode ser usado quando há inflamação. No módulo, `16–<20%` é mostrado como `limítrofe`, não como diagnóstico.
- **DRC — Brasil:** o PCDT nacional de anemia na DRC (Portaria SAS/MS nº 365/2017, anexo alterado em 2018; página do Ministério atualizada em 22/01/2025) usa TSAT `<20%` junto com ferritina: ferritina `<100 ng/mL` fora da hemodiálise e `<200 ng/mL` em hemodiálise para deficiência sistêmica; os intervalos de ferritina são diferentes para deficiência com ferro restrito. O mesmo PCDT usa ferritina `>500 ng/mL` e TSAT `>30%` como critério de exclusão do protocolo de reposição, não como diagnóstico isolado de sobrecarga. Fonte oficial: [Ministério da Saúde — Anemia na DRC](https://www.gov.br/saude/pt-br/assuntos/pcdt/a/anemia-na-doenca-renal-cronica,pdf).
- **DRC — internacional:** a [KDIGO 2026](https://kdigo.org/wp-content/uploads/2026/04/KDIGO-2026-Anemia-in-CKD-Guideline.pdf) define deficiência usando TSAT e ferritina em conjunto (por exemplo, TSAT `<20%` com ferritina baixa ou alta). Para decisões de ferro em anemia da DRC, os limites dependem da modalidade: fora da diálise/diálise peritoneal, ferritina `<100` com TSAT `<40%` ou ferritina `100–<300` com TSAT `<25%`; em hemodiálise, ferritina `≤500` com TSAT `≤30%`; a diretriz orienta reter ferro de rotina se ferritina `>700` ou TSAT `≥40%`. Esses limites não são aplicados por este módulo, que não coleta ferritina, hemoglobina ou modalidade de diálise.
- **Sobrecarga/hemocromatose:** a [AASLD](https://www.aasld.org/practice-guidelines/management-hemochromatosis) usa TSAT `≥45%` como gatilho de avaliação em pessoas com suspeita clínica, história familiar ou doença hepática, em conjunto com ferritina e investigação apropriada; não é diagnóstico de hemocromatose por si só. A EASL também exige ferritina e contexto/genótipo, com limiares diferentes por sexo em portadores de HFE. O módulo chama `≥45%` de `elevado` apenas como corte de rastreio contextual.

Variação diurna e pós-prandial do ferro, inflamação, doença hepática, transfusão e uso recente de ferro podem alterar o IST. O resultado deve ser lido com o painel de ferro completo e o intervalo do laboratório, sem inferir etiologia, iniciar ou interromper tratamento a partir deste cálculo isolado.

## Referências primárias

- [Mayo Clinic Laboratories — Iron and Total Iron-Binding Capacity, Serum (SFEC)](https://www.mayocliniclabs.com/test-catalog/overview/621385).
- [ARUP Laboratories — Iron and Iron Binding Capacity (0020420)](https://ltd.aruplab.com/Tests/Pub/0020420).
- [Ministério da Saúde — PCDT Anemia na Doença Renal Crônica](https://www.gov.br/saude/pt-br/assuntos/pcdt/a/anemia-na-doenca-renal-cronica,pdf).
- [KDIGO 2026 Clinical Practice Guideline for Anemia in CKD](https://kdigo.org/wp-content/uploads/2026/04/KDIGO-2026-Anemia-in-CKD-Guideline.pdf).
- [AASLD — Management of Hemochromatosis](https://www.aasld.org/practice-guidelines/management-hemochromatosis) e [guideline de 2011 (PDF)](https://www.aasld.org/sites/default/files/2022-07/Diagnosis%20and%20Management%20of%20Hemochromatosis%202011.pdf).
- [EASL Clinical Practice Guidelines on haemochromatosis (PubMed)](https://pubmed.ncbi.nlm.nih.gov/35662478/).
