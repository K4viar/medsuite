# Escala de Glasgow Pediátrica

Last reviewed: 2026-08-01.

Status: resumo da implementação respaldado pelo código e pelas fontes abaixo; não constitui validação clínica independente.

## Escopo implementado

Módulo: `src/apps/neurology-stroke-coma/coma-scales/modes/glasgow-pediatrica/`.

O modo é restrito a crianças menores de 5 anos, representadas por idade inteira de 0 a 59 meses. A idade seleciona a tabela de descritores antes da pontuação:

- 0–23 meses: descritores de lactente, incluindo balbucio/choro/gemido e resposta motora espontânea/retirada ao toque;
- 24–59 meses: descritores de criança, com resposta verbal e obediência a comandos compatíveis com o desenvolvimento.

O protocolo brasileiro consultado apresenta as linhas como lactentes menores de 2 anos e crianças maiores de 2 anos, deixando a escrita literal ambígua exatamente aos 2 anos. O runtime resolve esse limite de forma explícita e determinística: 24 meses usa a tabela de criança. A idade é digitada em meses completos e nunca arredondada.

Reilly et al. demonstraram a necessidade de uma escala apropriada para crianças abaixo de 5 anos, mas a tabela de duas faixas implementada aqui é rastreada ao protocolo brasileiro HINSG/SESA-ES de 2026; não se atribui falsamente essa tabela exata ao artigo de Reilly.

## Pontuação, dados ausentes e interpretação

- Olhos: 1–4; verbal: 1–5; motor: 1–6; total completo: 3–15.
- O formulário inicia sem idade ou componentes selecionados.
- Cada componente aceita `NT`; intubação/traqueostomia é `VNT`, nunca V1.
- Qualquer componente NT suprime o total e preserva os componentes observados. Na seção *Disability*, o Resuscitation Council UK (2025) apresenta AVPU/AVDI, Glasgow total e resposta motora isolada como observações distintas. O aplicativo calcula Glasgow completo apenas após examinar E/V/M.
- Idade fracionária, negativa, acima de 59 meses ou componente fora do domínio é rejeitado.
- Para a classificação pediátrica do TCE, este modo implementa o protocolo brasileiro HINSG/SESA-ES (2026): 14–15 leve, 9–13 moderado e 3–8 grave. O NICE NG232 apresenta a convenção internacional 13–15, 9–12 e 3–8; a diferença é intencional e o runtime não mistura as duas vias. Nenhuma dessas faixas é categoria universal de coma ou decisão terapêutica isolada.

Sedação, bloqueio neuromuscular, convulsões, atraso do desenvolvimento, barreira linguística/auditiva e o basal da criança devem ser documentados e contextualizados.

## Testes

`calculate.test.ts` protege idades 0/23/24/59 e rejeita 60/idade fracionária; verifica seleção dos descritores nos dois lados do limite; cobre os cutoffs brasileiros de TCE abaixo/no/acima (8/9 e 13/14), mínimo 3, máximo 15, E/V/M NT, intubação e formulário inicialmente vazio. O teste estático confirma limites do input, a divergência de classificação visível e o estado incompleto acessível.

## Fontes

- Reilly PL, et al. Assessing the conscious level in infants and young children: a paediatric version of the Glasgow Coma Scale. Childs Nerv Syst. 1988;4(1):30-33. DOI: https://doi.org/10.1007/BF00274080
- Resumo do estudo de Reilly, PMID 3135935: https://pubmed.ncbi.nlm.nih.gov/3135935/
- Hospital Infantil Nossa Senhora da Glória/SESA-ES. Protocolo de manejo de traumatismo cranioencefálico no pronto-socorro, 2026: https://saude.es.gov.br/media/HINSG/prt-hinsg-018-manejo-de-traumatismo-cranioencefalico-no-pronto-socorro.pdf
- NICE. Head injury: assessment and early management (NG232): https://www.nice.org.uk/guidance/NG232/chapter/recommendations
- Resuscitation Council UK. Paediatric Basic Life Support Guidelines 2025: https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/paediatric-basic-life-support-guidelines
