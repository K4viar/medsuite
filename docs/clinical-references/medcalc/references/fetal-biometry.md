# Fetal Biometry

Last documentation review: 2026-11-21

Status: audited, deliberately narrow runtime. Only source-verified core Hadlock curves are exposed.

## Current clinical scope

FEBRASGO 2025 and ISUOG identify BPD/DBP, HC/CC, AC/CA, and FL/femur as standard fetal biometric measurements. The runtime therefore exposes only:

- DBP, CC, CA, and femur expected values by known GA using Hadlock et al. 1984;
- comparison of an **already estimated fetal weight** (PFE) with the Hadlock et al. 1991 weight-by-GA curve.

The PFE field does not calculate weight from DBP/CC/CA/femur. No unverified organ, ocular, mandibular, thoracic, Doppler, Chitty, or Jeanty formula is registered in the executable measurement catalog. Older helper files may remain in the module for historical migration work, but they are outside the audited runtime and cannot be selected by the UI/evaluator.

## Formula map

Exact GA is `weeks + days / 7`. Length equations output centimeters and are converted to millimeters.

| Runtime ID | Published regression | SD | Audited domain |
| --- | --- | ---: | ---: |
| `bpd` | `(-3.08 + 0.41*GA - 0.000061*GA^3) * 10` | 3 mm | 12-40 weeks |
| `hc_hadlock` | `(-11.48 + 1.56*GA - 0.0002548*GA^3) * 10` | 10 mm | 12-40 weeks |
| `ac_hadlock` | `(-13.3 + 1.61*GA - 0.00998*GA^2) * 10` | 13.4 mm | 12-40 weeks |
| `femur_hadlock` | `(-3.91 + 0.427*GA - 0.0034*GA^2) * 10` | 3 mm | 12-40 weeks |
| `efw_hadlock` | `ln(PFE) = 0.578 + 0.332*GA - 0.00354*GA^2` | 0.12 on the natural-log scale (about 12.7%) | 10-40 weeks |

Hadlock 1984 Table III tabulates measurements by known age from 12 to 40 weeks. Table I lists 12–42 weeks for the inverse regressions predicting age from measurements. The study enrolled pregnancies at 14–42 weeks. Hadlock 1991 reports a natural-log weight model with SD 0.12 and describes the corresponding residual variability as approximately 12.7%; the implementation conservatively treats its published 10-40-week table as the non-extrapolated range. These are descriptive Hadlock references developed in predominantly white/low-risk cohorts, not a universal population standard.

### Hadlock 1991 equation-versus-table divergence

The critical percentiles printed in the original Hadlock 1991 table do not exactly match percentiles recalculated from the natural-log regression printed in the same article. Roberts et al. 2025 demonstrated that this difference can change classification around the 10th percentile and recommended preferring the equation when increased FGR detection is intended, while noting that additional validation is needed.

This module implements the stated regression directly: `z = (ln(measured PFE) - predicted ln(PFE)) / 0.12`, followed by the normal CDF. It does not interpolate the discrete printed percentile table. The divergence is visible in the UI, which instructs the clinician to confirm the curve used by the reporting service near P10/P90.

## Runtime rules

- GA must be explicit and within 10w0d-42w6d. At least one nonblank supported measurement is required.
- Formula-specific values outside the audited domain remain calculable only with an extrapolation warning; for example, Hadlock 1984 measures at 10-11w6d or after 40w0d, and PFE after 40w0d.
- The parser accepts a positive decimal with comma or point and compatible explicit units (`mm`/`cm`, `g`/`kg`). It rejects mixed separators and ambiguous bare gram input such as `1.000`; use `1000` g or explicit `1,0 kg`.
- Means and SDs follow the source equations. DBP/CC/CA/femur use measurement-scale SDs; PFE uses the Hadlock natural-log SD of 0.12. The rational polynomials use the complete gestational age in days. The percentile and z-score flags use the unrounded mean and z-score. Only the displayed mean and z-score are rounded. Percentiles are not clipped to P1/P99.
- Broad plausibility guards are technical input checks, not clinical reference limits.
- `|z| >2` requests confirmation of measurement, GA, and reference; it is not a diagnosis.
- CA/PFE below P10 or above P90 generates a growth-screening warning. AC or EFW below P3 can meet the isolated Delphi criterion for FGR in the absence of congenital anomalies (ISUOG Table 2). The clinician confirms gestational dating, measurements and eligibility.

## Interpretation safeguards

FEBRASGO and ISUOG require a previously established GA to assess growth. Serial growth needs at least two examinations separated in time (ISUOG 2019 says typically at least 3 weeks to limit false-positive growth calls); the same late examination should not both date the pregnancy and diagnose abnormal growth. EFW itself has meaningful measurement error (commonly 10-15%), and CA/PFE percentiles must be integrated with anatomy, Doppler when indicated, maternal context, and trajectory.

The module therefore does not:

- redate an established DPP from later biometry;
- diagnose fetal growth restriction, macrosomia, skeletal dysplasia, placental insufficiency, or anemia;
- choose the best chart for every population;
- calculate PFE from component measurements;
- present Doppler indices as interchangeable screening percentiles.

## Source links

- FEBRASGO, Protocolo de Obstetrícia nº 43, Femina 2025 (official PDF): https://docs.bvsalud.org/biblioref/2025/09/1619912/femina-2025-536-831-835.pdf
- ISUOG Practice Guidelines: ultrasound assessment of fetal biometry and growth (official): https://www.isuog.org/resource/isuog-practice-guidelines-ultrasound-assessment-of-fetal-biometry-and-growth-pdf.html
- ISUOG Practice Guidelines: performance of third-trimester obstetric ultrasound scan (2024): https://www.isuog.org/resource/isuog-practice-guidelines-performance-of-third-trimester-obstetric.html
- Hadlock et al. 1984 public primary PDF: https://obgyn.utoronto.ca/sites/default/files/Hadlock%20Radiology%201984.pdf
- Hadlock et al. 1984 DOI: https://doi.org/10.1148/radiology.152.2.6739822
- Hadlock et al. 1991 public primary PDF: https://obgyn.utoronto.ca/sites/default/files/Hadlock%20Growth%20Chart-Radiology-1991.pdf
- Roberts et al. 2025, equation-versus-table reanalysis: https://doi.org/10.1016/j.ajog.2025.03.032
- LOINC mapping for Hadlock 1991 EFW curve: https://loinc.org/33162-9/
