# Gradiente de albumina soro-ascite (GASA/SAAG)

Última revisão clínica: 2026-08-01.

O identificador histórico `gradiente-de-abumina-soro-ascite-gasa` é preservado para não quebrar rotas e aliases, apesar do erro ortográfico original.

## Cálculo e interpretação

```text
GASA (g/dL) = albumina sérica − albumina do líquido ascítico
```

As duas amostras devem ser colhidas no mesmo período.

O formulário aceita albumina sérica de `0,1–8 g/dL` e albumina ascítica de `0–8 g/dL` para rejeitar entradas ausentes, não finitas ou grosseiramente implausíveis. Esses guardrails não são limites fisiológicos do GASA nem mudam o ponto de corte.

- `GASA ≥1,1 g/dL`: gradiente alto, sugere ascite associada à hipertensão portal;
- `GASA <1,1 g/dL`: gradiente baixo, sugere investigar etiologias sem hipertensão portal.

O núcleo subtrai as concentrações decimais exatamente e compara a diferença com 1,1 g/dL. A exibição com duas casas ocorre após a classificação.

Um gradiente negativo é matematicamente possível quando a albumina ascítica supera a sérica e permanece na faixa baixa; ele não é convertido para zero.

## Significado clínico

Runyon et al. avaliaram 901 pares de amostras e relataram acurácia de 96,7% para a classificação pelo gradiente. A AASLD atual usa `≥1,1 g/dL` como padrão fortemente sugestivo de hipertensão portal, e protocolo assistencial brasileiro da EBSERH emprega o mesmo limiar.

Também foi revisado o protocolo HC-UFMG/EBSERH de 2026. Ele escreve `>1,1` e `<1,1`, deixando a igualdade sem classificação; por isso não foi usado para alterar o limite inclusivo estabelecido no estudo original, na AASLD e no protocolo brasileiro de 2023.

O GASA classifica um mecanismo fisiopatológico; não mede gravidade e não estabelece sozinho a causa. Deve ser integrado a proteína total do líquido, contagem celular, cultura, citologia e contexto clínico.

## Evidência e referências

- Runyon BA, Montano AA, Akriviadis EA, Antillon MR, Irving MA, McHutchison JG. The serum-ascites albumin gradient is superior to the exudate-transudate concept in the differential diagnosis of ascites. Ann Intern Med. 1992;117(3):215-220. DOI: https://doi.org/10.7326/0003-4819-117-3-215
- Hoefs JC. Serum protein concentration and portal pressure determine the ascitic fluid protein concentration in patients with chronic liver disease. J Lab Clin Med. 1983;102(2):260–273. [PubMed](https://pubmed.ncbi.nlm.nih.gov/6864073/)
- AASLD Liver Fellow Network. Why Timing Matters: Paracentesis on Admission for Cirrhosis with Ascites. 2025. https://www.aasld.org/liver-fellow-network/core-series/why-series/why-timing-matters-paracentesis-admission-cirrhosis
- EBSERH/HC-UFTM. Manejo de ascite e suas complicações — descompensação do cirrótico em ascite na sala de urgência. Versão 2, 2023. https://www.gov.br/ebserh-e-covid-19-confira-a-situacao-nos-hospitais-universitarios-federais-em-29-de-maio/pt-br/hospitais-universitarios/regiao-sudeste/hc-uftm/documentos/protocolos-assistenciais/PRT.CPAM.027ManejodeasciteesuascomplicaesDescompensaodocirrticoemascitenaSaladeUrgnciaverso2.pdf
- EBSERH/HC-UFMG. Abordagem da ascite em pacientes inscritos para transplante hepático. Versão 1, 2026. https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-sudeste/hc-ufmg/saude/protocolos-assistenciais-hc-ufmg-ebserh/PR_370_Abordagem_ascite_pacientes_inscritos_transplante_hepatico_V01.pdf

## Testes de proteção

Os testes cobrem caso independente, gradientes `1,09/1,10/1,11`, regressão do artefato `2,4 − 1,3`, valor `1,05` sem promoção por arredondamento, gradiente negativo, limites físicos, ausentes, não finitos, vírgula decimal, contrato do resultado e caminho público da suite.
