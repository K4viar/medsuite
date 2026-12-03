# QT corrigido (QTc)

Last documentation review: 2026-07-21

## Escopo implementado

Calculadora para adultos com QRS `<120 ms` e ritmo regular sem estimulação ventricular. Recebe QT em milissegundos e exatamente uma fonte de frequência — frequência cardíaca ou RR — e mostra Bazett, Fridericia, Framingham e Hodges.

O resultado principal segue a Diretriz da Sociedade Brasileira de Cardiologia (SBC) sobre análise de ECG de 2022:

- entre 60 e 90 bpm, usa Bazett;
- abaixo de 60 ou acima de 90 bpm, usa a fórmula linear de Framingham e mantém Hodges visível para comparação;
- considera como máximo aceito 450 ms em homens e 470 ms em mulheres;
- sinaliza QTc `<340 ms` como curto;
- sinaliza QTc `>=500 ms` como prolongamento marcado e risco aumentado no contexto apropriado.

Os valores limítrofes são classificados com o resultado matemático antes do arredondamento visual de uma casa decimal.

## Fórmulas

- Bazett: `QT / sqrt(RR)`, com RR em segundos. Bazett HC. Heart. 1920;7:353-370.
- Fridericia: `QT / RR^(1/3)`. Fridericia LS. Acta Med Scand. 1920;53:469-486.
- Framingham: `QT + 154 * (1 - RR)`. Sagie A, et al. Am J Cardiol. 1992;70(7):797-801. https://doi.org/10.1016/0002-9149(92)90562-D
- Hodges: `QT + 1.75 * (FC - 60)`. Hodges M, et al. J Am Coll Cardiol. 1983;1(2):694.

## Fontes vigentes e divergência explícita

- Fonte brasileira prioritária: Samesima N, et al. Diretriz da SBC sobre análise e emissão de laudos eletrocardiográficos — 2022. Arq Bras Cardiol. 2022;119(4):638-680. DOI: https://doi.org/10.36660/abc.20220623. PDF consultado: https://abccardiol.org/wp-content/uploads/articles_xml/0066-782X-abc-119-04-0638/0066-782X-abc-119-04-0638.x47208.pdf
- Referência internacional para risco hospitalar: Drew BJ, et al. Prevention of torsade de pointes in hospital settings. Circulation. 2010;121:1047-1060. DOI: https://doi.org/10.1161/CIRCULATIONAHA.109.192704; PubMed: https://pubmed.ncbi.nlm.nih.gov/20142454/
- Contexto internacional atualizado para arritmias induzidas por fármacos: Tisdale JE, et al. Circulation. 2020;142:e214-e233. DOI: https://doi.org/10.1161/CIR.0000000000000905

Há divergência material. A SBC 2022 aceita até 450 ms em homens e 470 ms em mulheres; a declaração AHA/ACCF usa o percentil 99 de 470/480 ms. A categoria principal segue a fonte brasileira e a divergência aparece em `CalculatorNote` no resultado.

## Restrições e interpretação

O avaliador rejeita idade `<18 anos`, QRS `>=120 ms`, ritmo irregular, estimulação ventricular e entrada ambígua com FC e RR simultâneos. Esses cenários exigem medição e interpretação específicas, como média de múltiplos ciclos, abordagem para QT/JT ou correção para condução intraventricular.

Um QTc isolado não diagnostica síndrome de QT longo, QT curto ou torsades. Medição manual, sintomas, história familiar, fármacos, eletrólitos e contexto clínico continuam necessários.

## Testes

`calculate.test.ts` cobre:

- exemplos independentes das quatro fórmulas;
- troca da estratégia em 60 e 90 bpm;
- limites brasileiros por sexo e divergência AHA/ACCF;
- abaixo, no ponto e acima de 340, 450, 470 e 500 ms;
- classificação pelo valor não arredondado;
- FC/RR exclusiva, limites de entrada, extremos e valores não finitos;
- idade adulta, QRS estreito e ritmo regular sem estimulação.
