# Escore de Padua

Last documentation review: 2026-07-21

Status: formula and cutoff verified against the original study and a current official Brazilian institutional protocol.

## Implemented scope

Padua applies to hospitalized adult medical patients. It assigns 3 points each for active cancer, previous VTE, reduced mobility >=3 days, and known thrombophilia; 2 for recent trauma/surgery within 1 month; and 1 each for age >=70, heart/respiratory failure, acute MI/ischemic stroke, acute infection/rheumatologic disease, BMI >=30, and hormonal treatment.

The high-risk threshold is `>=4`; `<4` is low risk. The app does not infer prophylaxis from the score and requires separate bleeding-risk, contraindication, and institutional-protocol assessment.

## Current Brazilian role

EBSERH HC-UFMG Protocol 304 (2022) reproduces Padua and the `<4`/`>=4` groups for adult ICU/hospital prophylaxis. Its Table 1 lists obesity without an explicit BMI threshold. Barbar Table 1 specifies BMI ≥30 kg/m², including exactly 30. It is an official institutional protocol, not a national society guideline; this scope is documented rather than generalized.

## Tests and sources

Tests cover all 11 factors, age 69/70, BMI around 30, score 3/4, adult applicability, missing input, and non-finite values.

- Barbar S, et al. J Thromb Haemost. 2010;8(11):2450-2457. DOI: https://doi.org/10.1111/j.1538-7836.2010.04044.x
- EBSERH HC-UFMG Protocol 304 (2022): https://www.gov.br/hubrasil/pt-br/hospitais-universitarios/regiao-sudeste/hc-ufmg/saude/protocolos-assistenciais-hc-ufmg-ebserh/PR_304_Profilaxia_tromboembolismo_venoso_pacientes_clinicos_cirurgicos_UTI_V01.pdf
