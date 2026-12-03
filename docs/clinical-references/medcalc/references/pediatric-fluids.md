# Pediatric Fluids

Last documentation review: 2026-08-01

## Implemented scope

Calculator: `src/apps/neonatal-pediatrics/pediatric-bedside-support/modes/pediatric-fluids/`

Provides arithmetic starting estimates for:

- hourly maintenance by the 4-2-1 shortcut;
- daily maintenance by Holliday-Segar;
- an optional, protocol-selected resuscitation aliquot;
- an optional water-deficit estimate from percentage weight loss.

The covered age is 1 completed month through 18 years (`1-216` integer months). Starting at 1 completed month is a conservative UI boundary around the 28-day lower limit used by SBP/AAP maintenance guidance; the few days between 28 days and 1 completed month are not represented by this coarse input. Weight is required and guarded at `0.5-120 kg`; those bounds prevent nonsensical input and are not clinical eligibility thresholds.

## Priority sources

- Sociedade Brasileira de Pediatria. **Fluidoterapia em Pediatria: solução de manutenção isotônica ou hipotônica?** PRONAP, volume 27, number 1, 2025, pages 23-57: https://www.sbp.com.br/fileadmin/user_upload/sbp/2025/julho/07/24906f-Pronap_cXXVII_n1_SITE.pdf
  - Covers ages 28 days to 18 years, Holliday-Segar, actual versus dry weight, severe dehydration at approximately 10-15%, isotonic maintenance, monitoring, special populations, and consideration of 50-80% maintenance in SIADH/edematous risk contexts.
- Holliday MA, Segar WE. **The maintenance need for water in parenteral fluid therapy.** Pediatrics. 1957;19(5):823-832. DOI: https://doi.org/10.1542/peds.19.5.823
  - Original daily maintenance method.
- Feld LG et al.; AAP Subcommittee on Fluid and Electrolyte Therapy. **Clinical Practice Guideline: Maintenance Intravenous Fluids in Children.** Pediatrics. 2018;142(6):e20183083. DOI: https://doi.org/10.1542/peds.2018-3083
  - For most patients from 28 days through 18 years who require maintenance IV fluid, recommends isotonic solutions with appropriate potassium chloride and dextrose; lists excluded populations.
- NICE. **Intravenous fluid therapy in children and young people in hospital (NG29).** Last updated 2020: https://www.nice.org.uk/guidance/ng29/chapter/Recommendations
  - Independently confirms daily Holliday-Segar, general 10 mL/kg resuscitation aliquots with reassessment, and cautions that daily needs rarely exceed 2,000 mL in females or 2,500 mL in males.
- Royal Children's Hospital Melbourne. [Clinical Practice Guidelines: Intravenous fluids](https://www.rch.org.au/clinicalguide/guideline_index/Intravenous_Fluids/). The maintenance-rate table gives the hourly 4–2–1 rule through 60 kg and a usual maximum of 100 mL/h above 60 kg. MedCalc displays the arithmetic extrapolation with the source limit in its high-volume warning.
- Wrightington, Wigan and Leigh Teaching Hospitals NHS Foundation Trust. [Paediatric IV Fluid Management, CG20-028, Fluid Calculations Sheet](https://www.wwl.nhs.uk/media/FOI/202526/08%20-%20November%202025/11146%20-%20Paediatric%20Medical%20Guideline_%20IV%20Fluid%20Management.pdf). The deficit estimate is body weight in kg × percentage dehydration × 10 mL.
- ANZCOR. **Guideline 12.2 – Paediatric Advanced Life Support.** Approved April 2026: https://www.anzcor.org/home/paediatric-advanced-life-support/guideline-12-2-paediatric-advanced-life-support-pals
  - Current PALS guidance uses 10 mL/kg crystalloid aliquots in its resuscitation pathway, with reassessment and adjustment to the clinical context.
- Sociedade Brasileira de Pediatria. **Novas diretrizes do Surviving Sepsis Campaign 2020 para o tratamento da Sepse e Choque Séptico em Pediatria.** 2021: https://www.sbp.com.br/fileadmin/user_upload/22924c-DC-Novas_diretrizes_Surviving_Sepsis_em_Pediatria.pdf
- Society of Critical Care Medicine. **Surviving Sepsis Campaign International Guidelines for the Management of Sepsis and Septic Shock in Children.** 2026: https://sccm.org/survivingsepsiscampaign/guidelines-and-resources/surviving-sepsis-campaign-pediatric-guidelines
  - The Brazilian 2021 summary and the current 2026 international guideline use 10-20 mL/kg aliquots for indicated septic shock, with limits determined by care setting, frequent reassessment, and discontinuation for resolved shock or fluid overload.

## Implemented calculations and rounding

- Hourly 4-2-1:
  - first 10 kg: `4 mL/kg/h`;
  - next 10 kg: `2 mL/kg/h`;
  - weight above 20 kg: `1 mL/kg/h`.
- Daily Holliday-Segar:
  - first 10 kg: `100 mL/kg/24 h`;
  - next 10 kg: `50 mL/kg/24 h`;
  - weight above 20 kg: `20 mL/kg/24 h`.
- The hourly estimate is rounded to `0.1 mL/h`; the daily estimate is rounded to the nearest whole mL. This preserves clinically meaningful fractional rates in small children.
- The 4-2-1 shortcut is not exactly equal to the daily Holliday-Segar result divided by 24. The UI presents them as separate approximations and explicitly warns against treating them as mathematically interchangeable.
- Bolus is absent unless the user confirms an indication and selects an aliquot. The evaluator accepts `10-20 mL/kg`; the UI exposes the common 10 and 20 mL/kg endpoints. Total aliquot volume is rounded to the nearest whole mL.
- Deficit: `weightKg * dehydrationPercent / 100 * 1000 mL`, rounded to the nearest whole mL. Percentage is optional and limited to `0-15%`; values from `10%` through `15%` trigger a severe-dehydration warning.

## Bolus guideline divergence

The calculator deliberately does not choose a resuscitation protocol:

- SBP 2025 illustrates 20 mL/kg in its general hospital flow.
- SBP 2021 and SCCM 2026 use 10-20 mL/kg aliquots in pediatric sepsis/septic shock, with different cumulative limits depending on intensive-care availability.
- NICE NG29 and ANZCOR 2026 use 10 mL/kg in their respective general/hypovolemic resuscitation contexts.

The arithmetic is therefore available only after explicit confirmation, and every computed aliquot carries a warning to follow the diagnosis-specific/local protocol, reassess hemodynamics and overload after each aliquot, and not repeat automatically. The previously implemented alert at an arbitrary absolute volume of 500 mL was removed because these sources do not define that universal cutoff.

## Clinical interpretation and exclusions

- The displayed maintenance is always the unadjusted 100% estimate.
- If the user confirms SIADH, hyponatremia, edema, or fluid-restriction risk, the result states that SBP 2025 recommends considering 50-80% depending on the specific context; it does not silently apply a restriction.
- If the daily estimate exceeds 2,000 mL, the NICE sex-specific upper-volume caution is surfaced rather than applying an unsupported cap without sex/context.
- The result prioritizes isotonic maintenance with glucose for the covered hospitalized population; potassium remains conditional on renal function, urine output, and serum level.
- This mode is not a neonatal, shock, diabetic-ketoacidosis, burn, neurocritical, cardiac, renal, hepatic, severe-malnutrition, dysnatremia, or free-water-loss protocol. Those settings require dedicated pathways.
- Oral/enteral fluid should be preferred whenever appropriate. A displayed number is not an IV prescription.

## Runtime and tests

Canonical path:

`App.tsx -> buildPediatricFluidsInput (form.ts) -> pediatricFluidsInputSchema.safeParse -> calculatePediatricFluids -> interpretPediatricFluids -> render`

- `calculate.test.ts` protects 10 kg and 20 kg boundaries below/at/above, fractional hourly rounding, age and weight bounds, required context, 10-20 mL/kg bolus limits, 10% and 15% dehydration boundaries, the 2,000 mL caution boundary, restriction warnings, and blank/invalid form data.
- `fixtures.ts` protects an independent 10 kg/5% case through the public evaluator and suite dispatcher.

## Audit changes

- Removed synthetic age, weight, and bolus defaults.
- Made bolus indication and restriction-risk context explicit rather than treating omission as a negative answer.
- Raised the unsupported bolus lower bound from 5 to 10 mL/kg and removed the unsupported 500 mL alert.
- Preserved one decimal in hourly rates instead of rounding small-child maintenance to a whole mL/h.
- Added severe-dehydration, high-volume, isotonic-solution, SIADH/restriction, and protocol-divergence warnings.
- Distinguished incomplete initial state from invalid parsed input and added native bounds, visible helper text, accessible labels, and live invalid-result announcements.
