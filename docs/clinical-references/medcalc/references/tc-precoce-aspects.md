# Escore de TC Precoce (ASPECTS)

Last documentation review: 2026-08-01

Whitebook coverage: `Escore de TC Precoce (ASPECTS)`.

## Escopo implementado

The module implements the original **ASPECTS clássico** for the symptomatic hemisphere in an adult with suspected acute ischemic stroke in the middle cerebral artery (MCA) territory. It is a descriptive imaging score, not a diagnosis or an independent reperfusion eligibility rule. The input is intentionally limited to non-contrast CT (NCCT); it does not implement CTA-source-image ASPECTS, CT-perfusion-derived core, MRI-DWI ASPECTS, or posterior-circulation `pc-ASPECTS`.

The original prospective cohort included 203 patients treated with alteplase within 3 hours and divided the MCA territory into ten regions. It supports the formula below but does not by itself validate current treatment cutoffs or populations outside that setting.

Implemented score:

```text
start at 10
subtract 1 for each region with early ischemic change:
caudate, lentiform nucleus, internal capsule, insula, M1, M2, M3, M4, M5, M6
```

Displayed bands:

- 8-10: limited early change.
- 6-7: intermediate early change.
- 0-5: extensive early change.

## Limitations

- ASPECTS is specific to early ischemic change in the MCA territory on noncontrast CT of the symptomatic hemisphere. It should not be silently transferred to posterior circulation, bilateral disease, hemorrhage, pediatric stroke, or a different imaging modality/variant.
- Every region must be explicitly assessed. A region that is not visible or cannot be assessed should not be marked “sem alteração”; the UI therefore stays incomplete until all ten selections are made.
- The score depends on image quality and trained interpretation. A second reader, stroke imaging protocol, or local radiology report may be needed when changes are subtle.
- It must be integrated with symptom onset/last-known-well, NIHSS, pre-stroke disability, vessel imaging, perfusion/core data when indicated, contraindications, and the local stroke pathway. It is not a treatment recommendation, a prognosis for an individual patient, or a substitute for a radiologist/stroke-team assessment.

## Current guideline context

- The Brazilian Ministry of Health PCDT for acute ischemic stroke (Portaria Conjunta SAES/SECTICS nº 29, 12 December 2023; official page updated 21 January 2025) describes ASPECTS as a 0–10 score and uses `ASPECTS <6` as an exclusion criterion for mechanical thrombectomy in its pathway up to 8 hours. For the 8–24-hour pathway, the PCDT uses perfusion/diffusion infarct-volume criteria rather than an ASPECTS-only rule: [official PCDT page](https://www.gov.br/saude/pt-br/assuntos/pcdt/a/acidente-vascular-cerebral-isquemico-agudo/view) and [official PDF](https://www.gov.br/saude/pt-br/assuntos/pcdt/a/acidente-vascular-cerebral-isquemico-agudo/%40%40download/file).
- The 2026 AHA/ASA acute ischemic stroke guideline replaces the 2018 guideline and 2019 update and expands endovascular treatment to selected patients with larger predicted cores, including trials with ASPECTS 3–5. This is a material international divergence from the older `>=6` selection shorthand and does not mean that every patient with ASPECTS 3–5 is eligible: [AHA/ASA guideline hub](https://professional.heart.org/en/science-news/2026-guideline-for-the-early-management-of-patients-with-acute-ischemic-stroke) and [guideline DOI](https://doi.org/10.1161/STR.0000000000000513).
- The ESO/ESMINT mechanical-thrombectomy guideline supports ASPECTS `>=6` as an example of a non-extensive core in early-window anterior-circulation LVO and recommends that patients with ASPECTS `<6` be studied in trials (the older recommendation predates the 2026 AHA/ASA large-core update): [ESO/ESMINT guideline](https://academic.oup.com/esj/article/4/1/6/8275858).

The result warning in the UI makes this divergence explicit. It deliberately does not calculate thrombectomy eligibility from the score.

## UX and safety behavior

- The ten region selectors start empty; “Não” means that the region was assessed and no early ischemic change was seen.
- Missing selections are rejected by the schema and the evaluator returns no score.
- The result displays the number of affected regions and a per-region breakdown, making the subtraction auditable.
- The result warning names the NCCT/symptomatic-hemisphere scope, the non-applicability of posterior-circulation/CTA/perfusion variants, and the need to combine ASPECTS with the complete reperfusion pathway.

References:

- Barber PA, Demchuk AM, Zhang J, Buchan AM. Validity and reliability of a quantitative computed tomography score in predicting outcome of hyperacute stroke before thrombolytic therapy. Lancet. 2000;355(9216):1670-1674. DOI: 10.1016/S0140-6736(00)02237-6. https://pubmed.ncbi.nlm.nih.gov/10905241/
- Ministério da Saúde (Brasil). Portaria Conjunta SAES/SECTICS nº 29, de 12 de dezembro de 2023. Protocolo Clínico e Diretrizes Terapêuticas do Acidente Vascular Cerebral Isquêmico Agudo. Página atualizada em 2025: https://www.gov.br/saude/pt-br/assuntos/pcdt/a/acidente-vascular-cerebral-isquemico-agudo/view.
- Prabhakaran S, et al. 2026 Guideline for the Early Management of Patients With Acute Ischemic Stroke: A Guideline From the American Heart Association/American Stroke Association. Stroke. 2026. DOI: https://doi.org/10.1161/STR.0000000000000513.
- Turc G, et al. ESO–ESMINT Guidelines on Mechanical Thrombectomy in Acute Ischaemic Stroke. Eur Stroke J. 2019;4(1):6-12. DOI: https://doi.org/10.1177/2396987319832140.
