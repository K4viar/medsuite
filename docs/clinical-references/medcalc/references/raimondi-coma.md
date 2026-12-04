# Escala de Raimondi (coma)

Last reviewed: 2026-08-01.

Status: resumo da implementação respaldado pelo código e pelas fontes abaixo; não constitui validação clínica independente.

## Escopo implementado

Módulo: `src/apps/neurology-stroke-coma/coma-scales/modes/raimondi-coma/`.

Implementa o Children's Coma Score de Raimondi e Hirschauer somente para a população original: crianças de 1 a 36 meses com traumatismo craniano fechado. O estudo foi retrospectivo, com casos de 1959–1978, e correlacionou o escore de admissão com desfecho.

O formulário exige idade inteira, confirmação do TCE fechado e seleção explícita dos três componentes. Idade 0, idade acima de 36 meses, valor fracionário ou contexto diferente é rejeitado; não há arredondamento.

## Tabela implementada

- Ocular (1–4): O4 segue objeto; O3 mantém motricidade ocular e pupilas reativas; O2 tem pupilas fixas **ou** motricidade ocular prejudicada; O1 tem pupilas fixas **e** motricidade ocular paralisada.
- Choro/respiração (1–3): CR3 chora; CR2 respira espontaneamente; CR1 apneia.
- Motor (1–4): M4 flexiona e estende; M3 retira à dor; M2 hipertonia; M1 flacidez.
- Total completo: 3–11, com valores maiores representando melhor resposta observada.

A distinção lógica `ou` em O2 versus `e` em O1 é preservada no código e nos testes.

## Dados não testáveis e interpretação

A publicação original não define uma regra para componente não testável. Como extensão conservadora de segurança, o runtime aceita `NT`, preserva os componentes observáveis e suprime o total em vez de imputar a pior resposta. Sedação, bloqueio neuromuscular, trauma ocular, intubação/ventilação e demais interferências exigem documentação.

Na revisão de 2026 deste módulo, não foi localizada recomendação oficial brasileira ou internacional atual que prefira Raimondi, nem cutoffs terapêuticos validados para o total. Portanto, a implementação remove faixas 3–7/8–10/11 e recomendações urgentes antes apresentadas sem sustentação primária. O resultado é descritivo e não substitui Glasgow pediátrica, exame neurológico, avaliação de via aérea ou manejo especializado.

## Testes

`calculate.test.ts` protege a tabela fonte, especialmente O2/O1, limites etários 1/36, mínimo 3, máximo 11, contexto TCE fechado obrigatório, valores inválidos/fracionários, cada componente NT, ausência de faixas inventadas e formulário inicialmente vazio.

## Fontes

- Raimondi AJ, Hirschauer J. Head injury in the infant and toddler: coma scoring and outcome scale. Child's Brain. 1984;11(1):12-35. DOI: https://doi.org/10.1159/000120157
- Página da publicação original na Karger: https://karger.com/cbr/article-abstract/11/1/12/54576/Head-Injury-in-the-Infant-and-ToddlerComa-Scoring
- Revisão de escalas pediátricas de coma: https://pmc.ncbi.nlm.nih.gov/articles/PMC5654209/
- Fonte secundária que reproduz a tabela e explicita as limitações do estudo original: https://livrepository.liverpool.ac.uk/3175219/1/367030_Vol2.pdf
