import type { CalculatorMetadata } from "../../../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "lawton",
  name: "Escala de Lawton",
  category: "functional-palliative",
  description: "Lawton-Brody binário de 8 domínios (0 a 8), versão moderna neutra por sexo",
  version: "1.1.0",
  references: [
    "Lawton MP, Brody EM. Gerontologist. 1969;9(3):179-186. https://doi.org/10.1093/geront/9.3_Part_1.179",
    "Hartford Institute for Geriatric Nursing. The Lawton Instrumental Activities of Daily Living (IADL) Scale. Revised 2019. https://hign.org/consultgeri/try-this-series/lawton-instrumental-activities-daily-living-iadl-scale",
    "Merck Manual Professional Edition. Lawton Instrumental Activities of Daily Living Scale. https://www.merckmanuals.com/professional/multimedia/table/lawton-instrumental-activities-of-daily-living-scale",
    "Santos RL, Virtuoso Júnior JS. Rev Bras Promoção Saúde. 2008;21(4):290-296. https://doi.org/10.5020/18061230.2008.p290 (versão brasileira; confiabilidade).",
    "Instituto Paulista de Geriatria e Gerontologia. Avaliação funcional do idoso (Índice de Lawton), versão 3-2-1 de 9 a 27 pontos. https://portal.saude.sp.gov.br/resources/ipgg/guias-e-manuais/ipgg-avaliacaofuncionaldoidoso.pdf",
  ],
  tags: [
    "lawton",
    "lawton brody",
    "atividades instrumentais",
    "funcionalidade",
    "geriatria",
    "whitebook",
  ],
};
