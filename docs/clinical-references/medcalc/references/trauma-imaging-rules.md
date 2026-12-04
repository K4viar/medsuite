# Trauma Imaging Rules

Last documentation review: 2026-11-21

## Implemented scope

Calculator: `src/apps/emergency-medicine/trauma-imaging-rules/`

Implements Canadian CT Head Rule (CCHR), Canadian C-Spine Rule, NEXUS C-spine, Ottawa Ankle/Foot Rules, and the adult Ottawa Knee Rule. Every mode returns applicability, triggered criteria, an imaging suggestion, and limitations.

The form starts with empty numeric values and tri-state findings (`present`, `absent`, or `not assessed`). It does not construct a clinical input or display a recommendation until every required numeric value is supplied and every finding relevant to the selected mode is explicit. A dedicated action confirms all still-unmarked findings in that mode as absent.

## Sources

- Canadian CT Head Rule: Stiell IG, et al. Lancet 2001. https://doi.org/10.1016/S0140-6736(00)04561-X
- ACEP mild traumatic brain injury clinical policy: Jagoda AS, et al. Ann Emerg Med 2023. https://doi.org/10.1016/j.annemergmed.2023.01.014
- Canadian C-Spine Rule: Stiell IG, et al. JAMA 2001. https://doi.org/10.1001/jama.286.15.1841
- NEXUS low-risk criteria: Hoffman JR, et al. N Engl J Med 2000. https://doi.org/10.1056/NEJM200007133430203
- Ottawa Ankle Rules: Stiell IG, et al. Ann Emerg Med. 1992;21(4):384–390. https://www.stepwards.com/wp-content/uploads/2016/08/1-s2.0-S0196064405826563-main.pdf
- Ottawa Ankle Rule adult definitions: NSW Agency for Clinical Innovation. https://aci.health.nsw.gov.au/ecat/appendices/ottawa-ankle-adult
- Ottawa Ankle Rule scope and exclusions: BC Guidelines, Ankle Injury. https://www2.gov.bc.ca/gov/content/health/practitioner-professional-resources/bc-guidelines/ankle-injury
- Ottawa Knee Rule: Stiell IG, et al. Ann Emerg Med 1995. https://doi.org/10.1016/S0196-0644(95)70106-0
- Ottawa Knee Rule adult definitions: NSW Agency for Clinical Innovation. https://aci.health.nsw.gov.au/ecat/appendices/ottawa-knee
- Brazilian trauma guidance: Secretaria de Estado da Saúde do Espírito Santo, Atendimento de Urgência ao Paciente Vítima de Trauma. https://saude.es.gov.br/Media/sesa/Protocolo/Diretriz%20Trauma.pdf

- Stiell IG, et al. CCHR prospective validation. JAMA. 2005;294:1511–1518. https://jamanetwork.com/journals/jama/fullarticle/201596
- BC Guidelines. Appropriate Use of CT for Minor Head Injury in Adults and Children. https://www2.gov.bc.ca/assets/gov/health/practitioner-pro/bc-guidelines/appropriate_imaging_full_guideline.pdf
- Hoffman JR, et al. NEXUS study methodology. Ann Emerg Med. 1998;32:461–469. https://sinaiem.org/wp-content/uploads/2016/11/Hoffman-Selective-cervical-spine-radiography-in-blunt-trauma-NEXUS.pdf
- Stiell IG, et al. Ottawa Knee derivation, full-text reproduction. Ann Emerg Med. 1995;26:405–413. https://citeseerx.ist.psu.edu/document?doi=cba8a95565dea657c073a551d7ac9ac66268c459&repid=rep1&type=pdf
- ACEP Clinical Policy on Mild Traumatic Brain Injury. Ann Emerg Med. 2023;81:e63–e105. https://pmc.ncbi.nlm.nih.gov/articles/PMC10617828/
- Stiell IG, et al. Canadian C-Spine Rule, full text. JAMA. 2001;286:1841–1848. https://jamanetwork.com/journals/jama/fullarticle/194296

## Rule definitions represented in the implementation

### Canadian CT Head Rule

- Population: blunt minor head injury within 24 hours, age at least 16 years, GCS 13-15, and witnessed loss of consciousness, definite amnesia, or witnessed disorientation.
- High- and medium-risk criteria: GCS below 15 at 2 hours, suspected open/depressed skull fracture, basal skull signs, at least 2 vomiting episodes, age at least 65 years, retrograde amnesia longer than 30 minutes, or dangerous mechanism.
- Basal skull signs are hemotympanum, raccoon eyes, CSF otorrhea/rhinorrhea, or Battle sign.
- The BC guideline and app use a pedestrian struck by a motor vehicle, occupant ejection, or a fall from more than 3 feet or five stairs. The 2005 JAMA validation rule box includes a fall from exactly 3 feet and amnesia of exactly 30 minutes. Its Table 2 and the BC guideline use more than 30 minutes for amnesia.
- The history must clearly establish trauma as the primary event. A primary seizure, syncope, or another preceding event makes the rule non-applicable.
- Penetrating skull injury, acute focal neurologic deficit, unstable vital signs or major/multiple trauma, anticoagulant use, clinically relevant antiplatelet therapy other than aspirin monotherapy, known coagulopathy/bleeding disorder, seizure before emergency assessment, return for reassessment, and pregnancy are modeled as exclusions. They always return `not-applicable`, even if an imaging criterion is present; they can never produce `no-image`.

The 2005 CCHR validation excluded obvious depressed skull fracture. The form has a combined suspected open or depressed fracture criterion, which triggers CT. ACEP 2023 supports withholding a rule-out decision for relevant antiplatelet use other than aspirin alone.

### Canadian C-Spine Rule

- Population represented by the app: blunt head or neck trauma within 48 hours, age at least 16 years, GCS 15, and stable vital signs. Patients must have neck pain or, when pain is absent, all three original eligibility findings: visible injury above the clavicles, no ambulation since the injury, and a dangerous mechanism.
- Penetrating neck trauma, acute paralysis, known vertebral disease/previous cervical surgery, prior evaluation of the same injury, and pregnancy return `not-applicable`.
- High-risk criteria are age at least 65 years, extremity paresthesias, or dangerous mechanism.
- Dangerous mechanism is fall from at least 3 feet/5 stairs, axial load to the head, motor-vehicle collision above 100 km/h or with rollover/ejection, motorized recreational vehicle event, or bicycle collision.
- Low-risk factors permitting active rotation assessment are simple rear-end collision, sitting in the emergency department, ambulation at any time, delayed onset of neck pain, or absence of midline cervical tenderness.
- A simple rear-end collision excludes being pushed into oncoming traffic, impact by a bus/large truck, impact by a high-speed vehicle, and rollover. Delayed neck pain means pain that did not start immediately after the injury.
- If a low-risk factor is present, inability to rotate actively 45 degrees left and right triggers imaging.

### NEXUS

- NEXUS enrolled patients who underwent cervical radiography in an emergency department for blunt trauma. The study excluded penetrating injury and imaging for nontraumatic indications.
- Imaging is avoided only when all five findings are absent: posterior midline cervical tenderness, focal neurologic deficit, altered alertness, intoxication, and painful distracting injury.

### Ottawa Ankle/Foot Rules

- The derivation enrolled adults with acute blunt ankle injury up to ten days before assessment. The refinement study enrolled adults with acute ankle injury. The 1997 implementation follow-up confirms the adult scope and the 10-day window, and excluded pregnancy, isolated skin injuries, referrals with prior radiographs and reassessments. https://onlinelibrary.wiley.com/doi/10.1111/j.1553-2712.1997.tb03783.x
- The app requires pain in the malleolar zone, the midfoot zone, or both.
- Pregnancy and an isolated skin injury without underlying musculoskeletal injury return `not-applicable`.
- The implementation also returns `not-applicable` for return visits, prior imaging for the same injury, multiple painful injuries/polytrauma, obvious deformity, altered consciousness, an unreliable examination or inability to communicate/follow instructions, and neurovascular or peripheral-nerve deficit. These patients need a trauma or local imaging pathway rather than a negative Ottawa result.
- Ankle radiography is triggered by malleolar-zone pain plus bony tenderness along the posterior edge of the distal 6 cm or tip of either malleolus.
- Foot radiography is triggered by midfoot-zone pain plus bony tenderness at the navicular or base of the fifth metatarsal.
- The functional criterion requires inability to take 4 steps both immediately after injury and during the emergency evaluation. One time point alone does not satisfy it.

### Adult Ottawa Knee Rule

- Stiell et al. (1995), Materials and Methods, p. 406, enrolled adults aged 18 or older within 7 days of acute blunt knee trauma. The field `acuteKneeInjury` records this mechanism.
- Return for reassessment, referral from another facility with radiographs of this injury, another fracture from the same trauma, isolated skin injury, multiple trauma, pregnancy, paraplegia, or altered level of consciousness return `not-applicable` before considering indications for radiography.
- Radiography is triggered by age at least 55 years, isolated patellar tenderness, fibular-head tenderness, inability to flex to 90 degrees, or inability to take 4 steps both immediately after injury and during the emergency evaluation.
- One weight-bearing time point alone does not satisfy the 4-step criterion.
- Since clinical version 2.0.0 the knee form and API require explicit boolean answers for `referredWithRadiographs` and `otherFracture`. An omitted answer leaves the form incomplete and returns `INVALID_INPUT` from the evaluator.

## Tests

- `calculate.test.ts` covers rule populations, exclusions, all imaging criteria, threshold boundaries, Ottawa time windows, exact malleolar landmarks, and the two-time-point 4-step definitions.
- `form.test.ts` proves numeric fields start empty, findings start unassessed, confirmation affects only the active mode, empty values are not coerced to zero, and no clinical input is built before all relevant data are explicit.
- `fixtures.ts` protects the public evaluator and interpretation contract.

## Limitations

- These rules support imaging decisions only in the populations in which they were derived or validated. High-risk clinical concern overrides a negative rule.
- Suspected open fracture, dislocation, neurovascular injury, infection, polytrauma, obvious deformity, or an unreliable examination require clinical assessment according to the local trauma pathway.
- SESA-ES recommends head CT for GCS 13 or 14 and individualized assessment for antithrombotics or coagulopathy (pp. 21 and 23, Flow 04). In suspected cervical spinal injury, Flow 05 (p. 25) routes GCS below 15 or specified clinical findings to cervical CT. These are local pathways.
- This module does not implement pediatric PECARN head trauma, advanced trauma imaging pathways, or local protocol overrides.
