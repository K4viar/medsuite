# Prognóstico no Mieloma Múltiplo (R-ISS)

Última revisão clínica: 2026-08-01.

Status: implementação code-backed do R-ISS clássico; não é uma validação independente nem uma recomendação terapêutica.

## Escopo implementado

O módulo calcula o Revised International Staging System (R-ISS) clássico do International Myeloma Working Group (IMWG) para mieloma múltiplo recém-diagnosticado (NDMM):

- ISS a partir de β2-microglobulina sérica e albumina sérica;
- R-ISS a partir do ISS, do estado do LDH em relação ao limite superior de normalidade (LSN) do laboratório e da citogenética de alto risco por FISH;
- interpretação contextual que mantém o escore histórico e informa as diferenças para R2-ISS e para a definição atual de alto risco IMS/IMWG.

O diagnóstico de mieloma múltiplo deve estar estabelecido antes do estadiamento. O R-ISS original foi desenvolvido e validado em pacientes com NDMM; o resultado não deve ser tratado como um modelo de recaída, nem aplicado a MGUS ou mieloma múltiplo assintomático como se fossem a população de validação.

## Fórmula e limites protegidos

### ISS

- Estágio I: β2-microglobulina `<3,5 mg/L` **e** albumina `≥3,5 g/dL`;
- Estágio III: β2-microglobulina `≥5,5 mg/L`, independentemente da albumina;
- Estágio II: todas as demais combinações.

O código usa `≥5,5 mg/L` no limite de ISS III. O resumo do artigo de Palumbo et al. imprime `>5,5`, mas a definição de ISS no texto/tabela do artigo, o artigo original do ISS (Greipp et al.) e o PCDT brasileiro usam `≥5,5`; a fronteira exata é protegida por teste.

### R-ISS clássico

- Estágio I: ISS I, LDH normal e ausência de alteração citogenética de alto risco;
- Estágio III: ISS III **e** LDH elevado **ou** citogenética de alto risco;
- Estágio II: todas as demais combinações.

No módulo, `LDH normal` significa resultado informado pelo laboratório como até o LSN (`≤ LSN`), e `LDH elevado` significa acima do LSN (`> LSN`). O artigo original descreve normal como `< LSN` e alto como `> LSN`, deixando o ponto exato sem categoria; como a entrada é categórica e não recebe o valor numérico do LDH, o app explicita a convenção operacional `≤ LSN` para evitar imputação silenciosa.

No R-ISS clássico, alto risco citogenético é a presença de **del(17p), t(4;14) ou t(14;16)** em FISH de plasmócitos (idealmente amostra enriquecida para células CD138+). Ganho/amplificação de 1q, del(1p), t(14;20), TP53 e outras alterações não são adicionados ao escore clássico.

Os campos laboratoriais aceitam apenas medições finitas e positivas (β2-microglobulina `0,1–100 mg/L`; albumina `0,1–10 g/dL`). Esses limites são guardas de entrada do formulário, não novos pontos de corte prognósticos.

## Papel clínico atual e versões não intercambiáveis

O PCDT do Ministério da Saúde (Portaria Conjunta SAES/SCTIE nº 90/2026, seção 3.4, Quadro 2) mantém o R-ISS para estadiamento e estratificação prognóstica. O artigo 4º revoga a DDT de 2023. O módulo preserva o R-ISS clássico para documentação, comparação de estudos e comunicação do estágio.

O R2-ISS foi publicado pelo European Myeloma Network no projeto HARMONY em 2022. Ele foi desenhado para discriminar melhor o grande grupo R-ISS II e usa pontuação aditiva com ISS II (1), ISS III (1,5), del(17p) (1), LDH alto (1), t(4;14) (1) e ganho/amplificação 1q (0,5), gerando quatro grupos (I–IV). O módulo não coleta 1q nem os componentes separados necessários e, portanto, **não calcula R2-ISS**; R-ISS e R2-ISS não devem ser misturados.

O consenso IMS/IMWG de 2025 revisou a definição de mieloma de alto risco com achados moleculares/genômicos e clínicos além dos três marcadores do R-ISS. Um R-ISS I–III nesta tela não exclui alto risco por critérios atuais e não substitui revisão hematológica do laudo de FISH, citogenética, NGS, doença extramedular ou demais fatores pertinentes.

As sobrevidas do artigo original (5 anos: 82% no R-ISS I, 62% no II e 40% no III) pertencem à coorte de 2015 e não são estimativas individuais contemporâneas; não são exibidas pelo app para evitar falsa precisão.

## Caminho de execução

`SimpleCalculatorApp` mantém o estado dos campos e `buildRIssInput` só produz entrada quando β2-microglobulina, albumina, LDH e citogenética foram escolhidos. `evaluateRIss` aplica `rIssInputSchema.safeParse`; entradas ausentes, não finitas, não positivas ou fora dos limites falham sem pontuação. Após validação, `calculateRIss` determina ISS, R-ISS, métricas e breakdown e cria a interpretação/warnings; `SimpleCalculatorApp` renderiza o resultado e as notas sem duplicar fórmula ou limiares.

## Arquivos de implementação

- `src/apps/internal-medicine/prognostico-no-mieloma-multiplo-r-iss/schema.ts`
- `src/apps/internal-medicine/prognostico-no-mieloma-multiplo-r-iss/form.ts`
- `src/apps/internal-medicine/prognostico-no-mieloma-multiplo-r-iss/calculate.ts`
- `src/apps/internal-medicine/prognostico-no-mieloma-multiplo-r-iss/fixtures.ts`
- `src/apps/internal-medicine/prognostico-no-mieloma-multiplo-r-iss/calculate.test.ts`
- `src/apps/internal-medicine/prognostico-no-mieloma-multiplo-r-iss/metadata.ts`

## Testes protegidos

Os testes focados cobrem:

- fixture representativa de R-ISS III;
- ISS I/II/III em torno de 3,5 g/dL, 3,5 mg/L e 5,5 mg/L;
- R-ISS I, II e III com LDH/citogenética isolados e combinados;
- limite exato de β2-microglobulina `5,5 mg/L` como ISS III;
- estado incompleto do formulário e campos ausentes;
- valores negativos, zero, não finitos, desconhecidos e fora do limite;
- contrato de saída pelo `rIssResultSchema`.

## Referências

### Fontes primárias e oficiais

- Palumbo A, Avet-Loiseau H, Oliva S, et al. Revised International Staging System for Multiple Myeloma: A Report From International Myeloma Working Group. *J Clin Oncol*. 2015;33(26):2863-2869. DOI: [10.1200/JCO.2015.61.2267](https://doi.org/10.1200/JCO.2015.61.2267). Texto integral disponível no [PMC4846284](https://pmc.ncbi.nlm.nih.gov/articles/PMC4846284/).
- Greipp PR, San Miguel J, Durie BGM, et al. International Staging System for Multiple Myeloma. *J Clin Oncol*. 2005;23(15):3412-3420. DOI: [10.1200/JCO.2005.04.242](https://doi.org/10.1200/JCO.2005.04.242).
- Brasil. Ministério da Saúde. PCDT do Mieloma Múltiplo. Portaria Conjunta SAES/SCTIE nº 90/2026. [PDF oficial](https://www.gov.br/saude/pt-br/assuntos/pcdt/m/mieloma-multiplo/@@download/file).
- Guedes A, Becker RG, Teixeira LEM. Mieloma múltiplo (Parte 1): atualização sobre epidemiologia, critérios diagnósticos, tratamento sistêmico e prognóstico. *Rev Bras Ortop*. 2023;58(3):361-367. DOI: [10.1055/s-0043-1770149](https://doi.org/10.1055/s-0043-1770149).
- D’Agostino M, Cairns DA, Lahuerta JJ, et al. Second Revision of the International Staging System (R2-ISS) for Overall Survival in Multiple Myeloma: EMN report within HARMONY. *J Clin Oncol*. 2022;40(29):3406-3418. DOI: [10.1200/JCO.21.02614](https://doi.org/10.1200/JCO.21.02614). [PubMed](https://pubmed.ncbi.nlm.nih.gov/35605179/).
- Avet-Loiseau H, Davies FE, Samur MK, et al. International Myeloma Society/International Myeloma Working Group Consensus Recommendations on the Definition of High-Risk Multiple Myeloma. *J Clin Oncol*. 2025;43(24):2739-2751. DOI: [10.1200/JCO-24-01893](https://doi.org/10.1200/JCO-24-01893). [PubMed](https://pubmed.ncbi.nlm.nih.gov/40489728/).

## Limitações e não objetivos

- Não calcula R2-ISS, IMS/IMWG high-risk, mSMART, GEP, NGS, MRD, risco de recaída ou risco de toxicidade.
- Não substitui diagnóstico, estratificação molecular completa, decisão terapêutica, elegibilidade para transplante ou julgamento de hematologia.
- Não infere ausência de citogenética quando o resultado não foi informado; a UI exige seleção explícita.
- A variável binária de LDH representa o LSN do laboratório responsável; não há conversão entre métodos ou unidades.
- A β2-microglobulina também se relaciona à função renal e carga tumoral; o R-ISS não separa esses mecanismos e não deve ser interpretado como medida isolada de carga tumoral.
