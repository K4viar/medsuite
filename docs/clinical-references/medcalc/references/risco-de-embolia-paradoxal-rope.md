# Escore RoPE

Last reviewed: 2026-08-01.

## Escopo implementado

O módulo estima a probabilidade de um forame oval patente (FOP) descoberto após AVC isquêmico criptogênico ser causal em vez de incidental. A entrada exige a faixa etária adulta e respostas explícitas para os cinco preditores clínicos e radiológicos do RoPE. O resultado também mostra a classificação PASCAL resumida, combinando RoPE alto (≥7) com característica anatômica de alto risco do FOP.

O cálculo é aplicável somente ao contexto validado de AVC criptogênico com FOP confirmado e investigação etiológica adequada. A interface não infere respostas ausentes nem transforma a classificação em indicação automática de fechamento.

## Fórmula e tabela de pontos

O escore é a soma dos pontos abaixo (máximo 10):

| Variável | Pontos |
| --- | ---: |
| Sem história de hipertensão | +1 |
| Sem história de diabetes | +1 |
| Sem AVC ou AIT prévios | +1 |
| Não fumante | +1 |
| Infarto cortical na imagem | +1 |
| 18–29 anos | +5 |
| 30–39 anos | +4 |
| 40–49 anos | +3 |
| 50–59 anos | +2 |
| 60–69 anos | +1 |
| ≥70 anos | +0 |

As faixas etárias e os cinco preditores reproduzem a tabela do artigo original e da diretriz ESO 2024. O formulário usa “infarto cortical” apenas quando documentado na imagem, não como sinônimo de qualquer infarto não lacunar.

## Estimativas da coorte original

O SCOPE reproduziu a tabela de Kent et al. com a fração atribuível ao PFO e a estimativa de recorrência de AVC/AIT em dois anos. A recorrência é entre os participantes com PFO (`n=1324`), e os números são estimativas de coorte, não risco individual:

| RoPE | Fração atribuível ao PFO (IC95%) | Recorrência AVC/AIT em 2 anos com PFO (IC95%) |
| --- | ---: | ---: |
| 0–3 | 0% (0–4) | 20% (12–28) |
| 4 | 38% (25–48) | 12% (6–18) |
| 5 | 34% (21–45) | 7% (3–11) |
| 6 | 62% (54–68) | 8% (4–12) |
| 7 | 72% (66–76) | 6% (2–10) |
| 8 | 84% (79–87) | 6% (2–10) |
| 9–10 | 88% (83–91) | 2% (0–4) |

O denominador, a prevalência de PFO de 25% assumida no cálculo atribuível e o caráter observacional dessa tabela são exibidos no resultado por meio de rótulos e avisos. Esses dados não são apresentados como prognóstico individual nem como risco residual após fechamento.

## Classificação PASCAL

O módulo implementa a tabela resumida do SCOPE/ESO:

| RoPE ≥7 | Característica anatômica de alto risco | Classe |
| --- | --- | --- |
| Não | Não | Improvável |
| Não | Sim | Possível |
| Sim | Não | Possível |
| Sim | Sim | Provável |

“Alto risco” significa grande shunt (mais de 20 bolhas no átrio esquerdo na ecocardiografia transesofágica) e/ou aneurisma do septo atrial com excursão maior que 10 mm, conforme a definição da ESO. A análise agrupada SCOPE usou excursão ≥10 mm. A entrada é binária porque o laudo ecocardiográfico deve fornecer a classificação anatômica; o módulo não interpreta a contagem de bolhas ou a medida do aneurisma.

## Orientação vigente e divergências

- A diretriz da European Stroke Organisation (ESO, 2024) recomenda discutir fechamento percutâneo em adultos de 18–60 anos com AVC relacionado ao FOP (classes PASCAL possível ou provável), depois de excluir causas alternativas. Para PASCAL improvável, sugere não fechar salvo fatores clínicos adicionais que elevem a probabilidade de causalidade.
- A diretriz SCAI recomenda fechamento em 18–60 anos com AVC associado ao PFO, independentemente de aneurisma ou tamanho do shunt; RoPE ≥7 pode identificar maior benefício, mas não é critério isolado.
- A American Academy of Neurology orienta investigação completa para causas alternativas e não recomenda fechamento rotineiro quando há mecanismo alternativo de maior risco.
- No Brasil, a Sociedade Brasileira de AVC enfatiza investigação etiológica cuidadosa, exclusão de outras causas e decisão individual, sem estabelecer um cutoff nacional independente de RoPE/PASCAL. Isso é uma lacuna de validação/guideline brasileira, não uma justificativa para extrapolar a diretriz internacional.

As diferenças de orientação aparecem no resultado como aviso e a recomendação textual é deliberadamente “não aplicável”: RoPE/PASCAL apoiam a discussão multidisciplinar, mas não prescrevem fechamento, antiagregação ou anticoagulação.

## Rastreabilidade

- Lógica clínica, estimativas e orientação do formulário: `lean/MedCalc/Calculators/Rope.lean`
- Schema: `src/apps/internal-medicine/risco-de-embolia-paradoxal-rope/schema.ts`
- Formulário: `src/apps/internal-medicine/risco-de-embolia-paradoxal-rope/form.ts`
- Fixtures e testes: `fixtures.ts` e `calculate.test.ts` no mesmo diretório

## Limitações e gaps

- O RoPE foi desenvolvido para AVC criptogênico em pacientes com FOP; não é validado para AVC com etiologia definida, FOP incidental sem AVC, população pediátrica ou avaliação de fechamento por outras indicações.
- A fração atribuível depende da prevalência populacional de FOP assumida (25%) e não mede causalidade individual. A estimativa de recorrência é histórica, entre pessoas com FOP, e não substitui prognóstico contemporâneo.
- PASCAL não inclui todos os fatores que podem elevar a causalidade clínica (por exemplo, TVP/TEP próxima ao evento, trombofilia, imobilidade ou platipneia-ortodeoxia); esses elementos exigem avaliação especializada.
- Não foi identificada validação nacional brasileira do RoPE/PASCAL ou cutoff nacional próprio; manter a decisão clínica e a documentação de incerteza é o comportamento intencional (`GAP` de evidência brasileira).

## Referências

- Kent DM, Ruthazer R, Weimar C, et al. An index to identify stroke-related vs incidental patent foramen ovale in cryptogenic stroke. *Neurology*. 2013;81(7):619–625. DOI: [10.1212/WNL.0b013e3182a08d59](https://doi.org/10.1212/WNL.0b013e3182a08d59).
- Kent DM, Saver JL, Kasner SE, et al. Evaluating Therapies to Prevent Future Stroke in Patients With Patent Foramen Ovale-Related Strokes — The SCOPE Study. PCORI; 2023. [Tabela RoPE/PASCAL](https://www.ncbi.nlm.nih.gov/books/NBK592989/pdf/Bookshelf_NBK592989.pdf) e [Apêndice, tabela de fração atribuível/recorrência](https://www.ncbi.nlm.nih.gov/books/NBK592989/bin/Kent_RS-SCOPE-2019-001_Appendix_A.pdf). DOI: [10.25302/04.2023.RS.SCOPE2019001](https://doi.org/10.25302/04.2023.RS.SCOPE2019001).
- Caso V, Turc G, Abdul-Rahim AZ, et al. European Stroke Organisation guideline on the diagnosis and management of PFO after stroke. *Eur Stroke J*. 2024;9(4):800–834. DOI: [10.1177/23969873241247978](https://doi.org/10.1177/23969873241247978). [Texto aberto](https://pmc.ncbi.nlm.nih.gov/articles/PMC11569559/).
- Kavinsky CJ, et al. SCAI Guidelines for the Management of Patent Foramen Ovale. *J Soc Cardiovasc Angiogr Interv*. 2022;1(4):100039. [Texto aberto](https://pmc.ncbi.nlm.nih.gov/articles/PMC11307505/).
- Messé SR, et al. Practice advisory update summary: Patent foramen ovale and secondary stroke prevention. *Neurology*. 2020;94(20):876–885. DOI: [10.1212/WNL.0000000000009443](https://doi.org/10.1212/WNL.0000000000009443).
- Sociedade Brasileira de AVC. [AVC e Forame Oval Patente](https://avc.org.br/pacientes/avc-e-forame-oval-patente/). Orientação brasileira sobre investigação e decisão individual.
