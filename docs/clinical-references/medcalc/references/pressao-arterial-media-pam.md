# Pressão arterial média

Last documentation review: 2026-07-21

## Escopo implementado

O módulo calcula uma aproximação indireta da pressão arterial média (PAM) a partir da pressão sistólica (PAS) e diastólica (PAD) da mesma aferição:

```text
PAM estimada = PAD + (PAS - PAD) / 3
             = (PAS + 2 × PAD) / 3
```

Não se trata de um instrumento clínico com uma publicação original única, mas de uma aproximação fisiológica convencional. A declaração científica da American Heart Association sobre aferição de pressão descreve seu uso para frequência cardíaca normal. Estudos de validação mostram que a duração relativa da sístole muda com a frequência cardíaca e que fórmulas corrigidas podem se aproximar melhor da média integrada da onda.

O valor calculado não substitui a PAM informada por um monitor oscilométrico validado nem a média obtida por integração da onda arterial invasiva.

## Contexto brasileiro vigente

O Protocolo de Sepse Adulto do HU-UFSC/Ebserh, emitido em 29 de agosto de 2024 e vigente até a revisão prevista para 2026, usa `PAM <65 mmHg` no contexto de hipotensão e choque séptico não responsivo à reposição volêmica. Esse corte não define normalidade para a população geral.

## Contexto internacional

A Surviving Sepsis Campaign de 2026 recomenda alvo inicial geral de `65 mmHg` em adultos com choque séptico e sugere uma faixa inicial de `60–65 mmHg` para aqueles com pelo menos 65 anos. O aplicativo não recolhe idade e usa 65 como valor contextual. A diretriz ESICM de choque circulatório de 2025 reforça a avaliação conjunta de perfusão e hemodinâmica, admite alvo maior em pacientes com hipertensão arterial crônica que melhorem com pressão mais alta e recomenda alvo inicial de pelo menos `80 mmHg` no trauma cranioencefálico grave. Portanto, o módulo não converte `65 mmHg` em alvo universal de conduta.

## Arredondamento e interpretação

- o valor principal é arredondado para o inteiro mais próximo, compatível com a apresentação habitual da pressão em mmHg;
- a interface também mostra uma casa decimal antes do arredondamento de tela;
- a comparação com `65 mmHg` usa o valor matemático não arredondado, para que `64,7` não seja reclassificado como acima do corte por aparecer como `65` no valor principal;
- valores abaixo de `65 mmHg` recebem tom de atenção, não de emergência universal;
- valores iguais ou acima de `65 mmHg` permanecem informativos e não são descritos como normais ou seguros;
- a interpretação exige técnica de aferição adequada, perfusão, pressão basal, comorbidades e trajetória clínica.

## Validação de entradas

PAS e PAD são obrigatórias, positivas e devem vir da mesma aferição. A PAS precisa ser maior que a PAD. O schema limita PAS a `400 mmHg` e PAD a `300 mmHg` para rejeitar erros grosseiros de entrada sem transformar os limites em faixas clínicas aceitáveis.

## Testes

Os testes focados cobrem a fórmula e a pressão de pulso, ausência e parcialidade de dados, PAS igual ou menor que PAD, zero, negativos implícitos pelo schema, máximos, arredondamento, valores abaixo, no ponto e acima de `65 mmHg`, tom não alarmista e presença das limitações de mensuração e das divergências de alvo.

## Referências

- Muntner P, et al. Measurement of Blood Pressure in Humans: A Scientific Statement From the American Heart Association. Hypertension. 2019;73:e35-e66. doi:10.1161/HYP.0000000000000087. https://pmc.ncbi.nlm.nih.gov/articles/PMC11409525/
- Razminia M, et al. Validation of a new formula for mean arterial pressure calculation: the new formula is superior to the standard formula. Catheter Cardiovasc Interv. 2004;63(4):419-425. doi:10.1002/ccd.20217. https://pubmed.ncbi.nlm.nih.gov/15558774/
- HU-UFSC/Ebserh. Protocolo de Sepse Adulto PS.PRT.COSEP.0002/24. Emissão: 29/08/2024; revisão prevista: 29/08/2026. https://www.gov.br/ebserh-intensifica-assistencia-a-distancia-como-estrategia-de-combate-a-covid-19/pt-br/hospitais-universitarios/regiao-sul/hu-ufsc/governanca/colegiados-internos/comite-de-seguranca-do-paciente-cosep/sepse/protocolo-de-sepse-adulto.pdf/%40%40download/file
- Evans L, et al. Surviving Sepsis Campaign: International Guidelines for Management of Sepsis and Septic Shock 2021. https://sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-guidelines-2021
- Monnet X, et al. ESICM guidelines on circulatory shock and hemodynamic monitoring 2025. Intensive Care Med. 2025;51:1971-2012. doi:10.1007/s00134-025-08137-z. https://www.esicm.org/icm-esicm-guidelines-circulatory-shock-haemodynamic-monitoring-2025/

- Society of Critical Care Medicine. [Surviving Sepsis Campaign 2026, initial mean arterial pressure](https://www.sccm.org/clinical-resources/guidelines/guidelines/surviving-sepsis-campaign-international-guidelines-for-management-of-sepsis-and-septic-shock-2026).
