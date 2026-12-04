# Escala de Coma FOUR

Last reviewed: 2026-08-01.

Status: resumo da implementação respaldado pelo código e pelas fontes abaixo; não constitui validação clínica independente.

## Escopo implementado

Módulo: `src/apps/neurology-stroke-coma/coma-scales/modes/coma-four/`.

O FOUR (Full Outline of UnResponsiveness) soma quatro domínios de 0 a 4 pontos: olhos (E), motor (M), reflexos de tronco encefálico (B) e respiração (R). Um exame completo varia de 0 a 16.

## Tabela e comportamento do runtime

- E4 inclui pálpebras abertas ou abertas pelo examinador com rastreamento ou piscar ao comando; E0 é ausência de abertura.
- M4 exige polegar para cima, punho fechado ou sinal de paz ao comando; M0 inclui ausência de resposta à dor ou estado mioclônico generalizado.
- B3 é uma pupila dilatada e fixa; B0 exige ausência dos reflexos pupilar, corneano e de tosse.
- A figura 1 de Iyer et al. (2009) atribui R1 quando o paciente respira acima da frequência do ventilador e R0 quando respira na frequência do ventilador ou está em apneia.
- Cada domínio também aceita `NT` como extensão conservadora do runtime. Se qualquer domínio não puder ser testado, o total fica indisponível; `NT` nunca recebe zero.
- O formulário começa sem respostas selecionadas e não fabrica FOUR 16/16.
- Não há arredondamento nem transformação numérica.

O instrumento original não define faixas universais leve/moderada/grave. Por isso, a implementação mostra total, componentes e evolução seriada, sem cutoff terapêutico ou recomendação baseada apenas no número.

## Uso atual verificado

- O protocolo internacional ENLS 5.0 da Neurocritical Care Society inclui o FOUR na avaliação do coma.
- Uma publicação oficial brasileira do Hospital Geral de Fortaleza de 2025 reproduz a tabela FOUR no contexto de terapia intensiva.
- Esses documentos confirmam uso atual, mas não autorizam extrapolar um cutoff prognóstico de uma população para outra.

## Testes

`calculate.test.ts` protege a tabela, o mínimo 0, o máximo 16, os itens de intubação R1/R0, a ausência de faixas inventadas, os quatro cenários NT, entrada incompleta e formulário inicialmente vazio. O teste estático da suíte verifica controles explícitos e opção NT.

## Fontes

- Wijdicks EFM, et al. Validation of a new coma scale: The FOUR score. Ann Neurol. 2005;58(4):585-593. DOI: https://doi.org/10.1002/ana.20611
- PubMed do estudo original: https://pubmed.ncbi.nlm.nih.gov/16178024/
- Neurocritical Care Society. ENLS 5.0, Approach to the Patient with Coma: https://www.neurocriticalcare.org/Portals/0/ENLS%205.0/ENLS%205.0%20Protocol%20-%20Coma.pdf
- Neurocritical Care Society. ENLS 5.0, versão para recursos limitados: https://www.neurocriticalcare.org/Portals/0/ENLS%205.0/Resource%20Limited/Resource%20Limited_Approach%20to%20the%20Patient%20With%20Coma.pdf?ver=iDfT6SKcPXxU4xF__sjs4A%3D%3D
- Hospital Geral de Fortaleza. A Árvore dos (novos) Intensivistas 2, 2025: https://www.ce.gov.br/hgf/wp-content/uploads/sites/26/2026/06/ELETRONICO-A-arvore-dos-novos-Intensivistas-2-Marcelo-Lopes-Barbosa-02-12-2025-ELETRONICO-versao-final-1-compactado.pdf
