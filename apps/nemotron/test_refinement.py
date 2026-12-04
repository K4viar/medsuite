import json
import math
from pathlib import Path
import unittest

from refinement import refine_segment


DEFAULTS = json.loads((Path(__file__).resolve().parents[2] / "packages/contracts/src/realtime/funnel1-defaults.json").read_text())
EVENT = {"kind": "final", "speakerId": "2", "segmentId": "2-1", "revision": 7,
         "text": "Prévia", "startedAtMs": 0, "endedAtMs": 2400}
FRAMES = (1, 2, 4, 8, 11, 12, 21, 22)


def hypothesis(text, score, *, confidence=None, tokens=1):
    words = text.split()
    return {"text": text, "score": score, "token_ids": [0] * tokens,
            "word_confidence": [1.0] * len(words) if confidence is None else confidence,
            "word_offsets": [{"word": word, "start_offset": i, "end_offset": i + 1}
                             for i, word in enumerate(words)]}


def refine(*hypotheses, **config):
    return refine_segment(EVENT, list(hypotheses), FRAMES, {**DEFAULTS, **config})


class RefinementTests(unittest.TestCase):
    def test_normalized_ranking_and_duplicate_support(self):
        hypotheses = [hypothesis("sim", -0.24, tokens=1), hypothesis("NÃO.", -0.4, tokens=4),
                      hypothesis("SIM!", -0.30, tokens=1), hypothesis("sim", -0.6, tokens=1)]
        event = refine(*hypotheses)
        self.assertEqual((event["text"], event["segmentId"], event["revision"]), ("NÃO.", "2-1", 8))
        item, = event["uncertainties"]
        alt, = item["alternatives"]
        self.assertEqual((item["surfaceText"], alt["text"], alt["supportCount"], alt["beamSize"]),
                         ("NÃO", "sim", 3, 4))
        self.assertAlmostEqual(alt["deltaScore"], 0.04)
        self.assertEqual(item["triggerReasons"], ["tight_beam_tie"])
        with self.assertRaises(ValueError):
            refine(hypothesis("teste", math.nan))

    def test_hesitation_keeps_a_function_word_on_its_own(self):
        top = hypothesis("com dor", 0, confidence=[0.93, 1])
        other = hypothesis("sem dor", -0.6)
        item, = refine(top, other)["uncertainties"]
        self.assertEqual((item["surfaceText"], item["triggerReasons"], item["wordConfidence"]),
                         ("com", ["beam_with_hesitation"], 0.93))
        self.assertFalse(refine(top, other, confThreshold=0.93)["uncertainties"])
        self.assertFalse(refine(top, other, dWide=0.299)["uncertainties"])

    def test_gap_uses_alternative_frames_and_separate_neighbor_confidence(self):
        top = hypothesis("Não, hoje.", 0, confidence=[0.9, 0.96])
        other = hypothesis("Não, consigo hoje.", -0.3)
        other["word_offsets"][1].update(start_offset=2, end_offset=4)
        item, = refine(top, other)["uncertainties"]
        self.assertEqual(item["triggerReasons"], ["gap_candidate"])
        self.assertEqual((item["surfaceText"], item["kind"], item["wordConfidence"], item["neighborConfidence"]),
                         ("", "deletion", None, 0.9))
        self.assertEqual((item["startMs"], item["endMs"], item["startChar"], item["endChar"]),
                         (320, 720, 5, 5))
        self.assertFalse(refine(top, other, dGap=0.149)["uncertainties"])

    def test_total_beam_collapse_keeps_low_confidence_without_inventing_alternatives(self):
        top = hypothesis("falta ar", 0, confidence=[0.84, 0.85])
        item, = refine(top, top, top, top)["uncertainties"]
        self.assertEqual((item["surfaceText"], item["kind"], item["alternatives"], item["triggerReasons"]),
                         ("falta", "low_confidence", [], ["low_confidence_collapse"]))
        other = hypothesis("sobra ar", -4)
        self.assertEqual(refine(top, other)["uncertainties"], [])

    def test_contiguous_join_and_overlapping_variant_use_one_span(self):
        top = hypothesis("Fico em segura!", 0)
        item, = refine(top, hypothesis("Fico insegura!", -0.08), top,
                       hypothesis("Fico em segu.", -0.10))["uncertainties"]
        self.assertEqual((item["surfaceText"], item["startChar"], item["endChar"]), ("em segura", 5, 14))
        self.assertEqual((item["startMs"], item["endMs"]), (160, 400))
        self.assertEqual([a["text"] for a in item["alternatives"]], ["insegura", "em segu"])

    def test_split_counts_beams_with_unrelated_distant_edits(self):
        top = hypothesis("Isso tente deixado isolada", 0)
        result = refine(top, hypothesis("Isso tem te deixado isolada", -0.06),
                        hypothesis("Isso tente deixado só", -0.88),
                        hypothesis("Isso tem te deixado só", -0.92))
        item, = result["uncertainties"]
        alt, = item["alternatives"]
        self.assertEqual((item["surfaceText"], alt["text"], alt["supportCount"]), ("tente", "tem te", 2))

    def test_empty_rank_one_can_carry_an_omission_without_neighbor_confidence(self):
        result = refine(hypothesis("", 0, tokens=0), hypothesis("Consigo!", -0.14))
        item, = result["uncertainties"]
        self.assertEqual(result["text"], "")
        self.assertEqual((item["startChar"], item["endChar"], item["neighborConfidence"]), (0, 0, None))
        self.assertEqual(item["alternatives"][0]["text"], "Consigo")

    def test_rank_one_insertion_and_unknown_confidence(self):
        top = hypothesis("E não dói.", 0, confidence=[None, None, 1])
        item, = refine(top, hypothesis("Não dói.", -0.08))["uncertainties"]
        self.assertEqual((item["kind"], item["surfaceText"], item["alternatives"][0]["text"]),
                         ("insertion", "E", ""))
        self.assertEqual((item["triggerReasons"], item["wordConfidence"]), (["tight_beam_tie"], None))

    def test_timestamp_prompt_tags_do_not_shift_an_original_unicode_span(self):
        top = hypothesis("🗣 Não, não.", 0)
        top["word_offsets"].insert(1, {"word": "<pt-BR>", "start_offset": 1, "end_offset": 2})
        alt = hypothesis("🗣 Não, sim.", -0.04)
        item, = refine(top, alt)["uncertainties"]
        self.assertEqual((item["surfaceText"], item["startChar"], item["endChar"]), ("não", 7, 10))
        self.assertEqual((item["startMs"], item["endMs"]), (320, 400))


if __name__ == "__main__":
    unittest.main()
