import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata: CalculatorMetadata = {
  id: "cage",
  name: "CAGE",
  category: "habits-screening-prevention",
  description: "Triagem breve de consequências relacionadas ao uso de álcool em adultos",
  version: "1.2.0",
  references: [
    "Ewing JA. Detecting alcoholism: The CAGE questionnaire. JAMA. 1984;252(14):1905-1907. DOI: 10.1001/jama.1984.03350140051025. https://pubmed.ncbi.nlm.nih.gov/6471323/",
    "Masur J, Monteiro MG. Braz J Med Biol Res. 1983;16(3):215-218. PMID: 6652293.",
    "Castells MA, Furlanetto LM. Rev Bras Psiquiatr. 2005;27(1):54-57. DOI: 10.1590/S1516-44462005000100012.",
    "Ministério da Saúde. Linha de Cuidado para Transtornos por Uso de Álcool no Adulto: Vigilância em saúde. https://linhasdecuidado.saude.gov.br/portal/transtornos-por-uso-de-alcool-no-adulto/atencao-psicossocial-especializada/vigilancia-saude/",
    "Ministério da Saúde. Caderneta Brasileira da Pessoa Idosa, 2026 (adaptação brasileira das perguntas CAGE). https://www.gov.br/saude/pt-br/composicao/saps/publicacoes/cadernetas-e-cartoes/caderneta-brasileira-da-pessoa-idosa/view",
    "NIAAA. Screen and Assess: Use Quick, Effective Methods. https://www.niaaa.nih.gov/health-professionals-communities/core-resource-on-alcohol/screen-and-assess-use-quick-effective-methods",
    "USPSTF. Unhealthy Alcohol Use in Adolescents and Adults: Screening and Behavioral Counseling Interventions. https://www.uspreventiveservicestaskforce.org/uspstf/recommendation/unhealthy-alcohol-use-in-adolescents-and-adults-screening-and-behavioral-counseling-interventions",
  ],
  tags: ["cage", "álcool", "alcoolismo", "triagem", "dependência álcool"],
};
