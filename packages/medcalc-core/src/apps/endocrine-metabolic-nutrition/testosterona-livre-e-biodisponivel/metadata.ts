import type { CalculatorMetadata } from "../../../registry/contracts";

export const metadata = {
  id: "testosterona-livre-e-biodisponivel",
  name: "Testosterona Livre e Biodisponível",
  category: "endocrine-metabolic-nutrition",
  description:
    "Estima testosterona livre e biodisponível pelo modelo de Vermeulen em adultos não gestantes; não classifica normalidade",
  version: "1.2.0",
  references: [
    "University Hospital of Ghent / ISSAM. Equações e exemplo de testosterona livre e biodisponível. https://www.issam.ch/freetesuit.htm",
    "Vermeulen A, et al. J Clin Endocrinol Metab. 1999;84(10):3666-3672. DOI: 10.1210/jcem.84.10.6079. https://pubmed.ncbi.nlm.nih.gov/10523012/",
    "Södergård R, et al. J Steroid Biochem. 1982;16(6):801-810. DOI: 10.1016/0022-4731(82)90038-3. https://pubmed.ncbi.nlm.nih.gov/7202083/",
    "Goldman AL, et al. Endocr Rev. 2017;38(4):302-324. DOI: 10.1210/er.2017-00025. https://academic.oup.com/edrv/article/38/4/302/3897170",
    "SBD. Hipogonadismo masculino na síndrome metabólica e DM2 (revisão 2024/ed. 2025). https://diretriz.diabetes.org.br/hipogonadismo-masculino-na-sindrome-metabolica-e-dm2/",
    "SBEM/SBU/ABEMSS. Joint Position Statement on Male Hypogonadism (2026). https://pmc.ncbi.nlm.nih.gov/articles/PMC13124176/",
    "EAU. Sexual and Reproductive Health Guidelines 2026, seção Male Hypogonadism. https://uroweb.org/guidelines/sexual-and-reproductive-health",
    "Endocrine Society. Testosterone Therapy in Men with Hypogonadism (2018). DOI: 10.1210/jc.2018-00229. https://doi.org/10.1210/jc.2018-00229",
  ],
  tags: [
    "testosterona livre",
    "testosterona biodisponível",
    "vermeulen",
    "shbg",
    "albumina",
    "whitebook",
  ],
} satisfies CalculatorMetadata;
