# NIHSS Item 9 Asset Provenance

Last documentation review: 2026-11-21

The March 2025 NINDS NIH Stroke Scale links below provide the copyrighted scene and object stimuli. The app opens those links in the system browser or in a new browser tab.

- [Description scene, NINDS PDF page 10](https://www.ninds.nih.gov/sites/default/files/2025-03/KnowStroke_NIHStrokeScale_March2025_508c.pdf#page=10)
- [Object naming, NINDS PDF page 11](https://www.ninds.nih.gov/sites/default/files/2025-03/KnowStroke_NIHStrokeScale_March2025_508c.pdf#page=11)
- [American Heart Association printable sheet](https://www.heart.org/-/media/Files/Professional/Quality-Improvement/Get-With-the-Guidelines/Get-With-The-Guidelines-Stroke/American-Stroke-Month/NIHSS-pictures-2024.pdf?sc_lang=en) provides the same scene on the left and the same object panel on the right as a fallback when the NINDS PDF is unavailable.

The Portuguese reading card adapts figure 4 in Anexo B of the Brazilian Ministry of Health’s 2020 _Linha de Cuidado do Acidente Vascular Cerebral (AVC) no Adulto_, printed p. 42. Pluma Health transcribed the sentences and reformatted them as an SVG, a PNG and plain text. These three files and the transcription below are distributed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/), separately from the software license.

- [Brazilian Ministry of Health, figure 4](https://bvsms.saude.gov.br/bvs/publicacoes/linha_cuidado_acidente_vascular_cerebral_adulto.pdf#page=42)

[NIHSS calculator reference](../../../../docs/clinical-references/medcalc/references/nihss.md)

## Local Asset Catalog

| Local file                   | Current use                                                |
| ---------------------------- | ---------------------------------------------------------- |
| `reading-sentences-ptbr.svg` | Portuguese reading-card stimulus rendered in patient mode. |
| `reading-sentences-ptbr.png` | Android reading card rasterized from the SVG.              |
| `reading-sentences-ptbr.txt` | Plain-text copy of the Portuguese reading-card sentences.  |

## Portuguese Reading Sentences

The wording is transcribed from figure 4. These sentences are stored in `reading-sentences-ptbr.txt` and rendered by `reading-sentences-ptbr.svg`:

1. `Você sabe como fazer.`
2. `De volta pra casa.`
3. `Eu cheguei em casa do trabalho.`
4. `Próximo da mesa, na sala de jantar.`
5. `Eles ouviram o Pelé falar no rádio.`

## Maintenance Notes

- Keep stimulus changes traceable to a local source file or a clearly cited external source.
- After editing the reading card SVG, regenerate the Android image with `rsvg-convert reading-sentences-ptbr.svg -o reading-sentences-ptbr.png`.
