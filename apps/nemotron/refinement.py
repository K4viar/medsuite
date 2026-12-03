import math
import re
import unicodedata
from dataclasses import dataclass
from itertools import groupby

from streaming_state import FRAME_MS


LEXEME = re.compile(r"\d+(?:[.,]\d+)+|[^\W_](?:[^\W_]|[\u0300-\u036f])*")
LANGUAGE_TAG = re.compile(r"<[a-zA-Z]{2,3}(?:[-_][a-zA-Z]{2,4})?>")


@dataclass(frozen=True)
class Word:
    key: str
    start_char: int
    end_char: int
    start_ms: int
    end_ms: int
    confidence: float | None


@dataclass
class Beam:
    text: str
    words: list
    score: float
    count: int = 1


def lexical_key(word):
    return unicodedata.normalize("NFC", word).casefold()


def ranked_beams(hypotheses, frames, bounds):
    if not hypotheses:
        raise ValueError("Beam vazio.")
    beams = {}
    for hypothesis in hypotheses:
        score = float(hypothesis["score"]) / (len(hypothesis["token_ids"]) + 1)
        if not math.isfinite(score):
            raise ValueError("Escore inválido.")
        text = hypothesis["text"]
        signature = tuple(lexical_key(match[0]) for match in LEXEME.finditer(text))
        previous = beams.get(signature)
        if previous is not None and previous.score >= score:
            previous.count += 1
            continue
        offsets = []
        for entry in hypothesis["word_offsets"]:
            label = entry["word"]
            if LANGUAGE_TAG.fullmatch(label):
                continue
            for match in LEXEME.finditer(label):
                lo, hi = entry["start_offset"], entry["end_offset"]
                if not 0 <= lo < hi <= len(frames):
                    raise ValueError("Intervalo de frames inválido.")
                start = max(bounds[0], frames[lo] * FRAME_MS)
                end = min(bounds[1], (frames[hi - 1] + 1) * FRAME_MS)
                if start > end:
                    raise ValueError("Palavra fora do segmento.")
                offsets.append((lexical_key(match[0]), start, end))
        if tuple(key for key, _, _ in offsets) != signature:
            raise ValueError("Palavras e timestamps incompatíveis.")
        words = []
        for token, confidence in zip(re.finditer(r"\S+", text), hypothesis["word_confidence"], strict=True):
            if confidence is not None and not 0 <= confidence <= 1:
                raise ValueError("Confiança de palavra inválida.")
            for match in LEXEME.finditer(token[0]):
                key, start, end = offsets[len(words)]
                words.append(Word(key, token.start() + match.start(), token.start() + match.end(),
                                  start, end, confidence))
        beams[signature] = Beam(text, words, score, 1 if previous is None else previous.count + 1)
    return sorted(beams.values(), key=lambda beam: beam.score, reverse=True)


def align(reference, observed):
    costs = [list(range(len(observed) + 1))]
    for i, source in enumerate(reference, 1):
        previous = costs[-1]
        row = [i]
        for j, target in enumerate(observed, 1):
            row.append(min(previous[j - 1] + (source.key != target.key), previous[j] + 1, row[-1] + 1))
        costs.append(row)
    i, j = len(reference), len(observed)
    steps = []
    while i or j:
        equal = bool(i and j and reference[i - 1].key == observed[j - 1].key)
        if i and j and costs[i][j] == costs[i - 1][j - 1] + (not equal):
            i -= 1
            j -= 1
            steps.append((2 * i + 1, j, equal))
        elif i and costs[i][j] == costs[i - 1][j] + 1:
            i -= 1
            steps.append((2 * i + 1, None, False))
        else:
            j -= 1
            steps.append((2 * i, j, False))
    return reversed(steps)


def word_slice(words, lo, hi):
    return words[lo // 2:(hi + 1) // 2]


def slice_text(beam, words):
    return beam.text[words[0].start_char:words[-1].end_char] if words else ""


def minimum_confidence(words):
    return min((word.confidence for word in words if word.confidence is not None), default=None)


@dataclass
class Site:
    lo: int
    hi: int
    reasons: set
    ranks: set


def collect_sites(top, beams, config):
    sites = []
    positions = []
    divergent = set()
    for rank, beam in enumerate(beams):
        positions.append([])
        delta = top.score - beam.score
        for equal, run in groupby(align(top.words, beam.words), key=lambda step: step[2]):
            run = list(run)
            positions[-1].extend(slot for slot, j, _ in run if j is not None)
            if equal:
                continue
            lo, hi = run[0][0], run[-1][0]
            changed = word_slice(top.words, lo, hi)
            confidence = minimum_confidence(changed)
            divergent.update(range(lo // 2, (hi + 1) // 2))
            reasons = set()
            if changed and delta <= config["dTie"]:
                reasons.add("tight_beam_tie")
            if confidence is not None and delta <= config["dWide"] and confidence < config["confThreshold"]:
                reasons.add("beam_with_hesitation")
            if any(slot % 2 == 0 for slot, _, _ in run) and delta <= config["dGap"]:
                reasons.add("gap_candidate")
            if reasons:
                sites.append(Site(lo, hi, reasons, {rank}))
    for index, word in enumerate(top.words):
        if index not in divergent and word.confidence is not None and word.confidence < config["collapseConfThreshold"]:
            sites.append(Site(2 * index + 1, 2 * index + 1, {"low_confidence_collapse"}, set()))
    merged = []
    for site in sorted(sites, key=lambda item: (item.lo, item.hi)):
        if merged and site.lo <= merged[-1].hi:
            previous = merged[-1]
            previous.hi = max(previous.hi, site.hi)
            previous.reasons.update(site.reasons)
            previous.ranks.update(site.ranks)
        else:
            merged.append(site)
    return merged, positions


def uncertainty(site, top, beams, positions, beam_size, identifier):
    original = word_slice(top.words, site.lo, site.hi)
    original_key = tuple(word.key for word in original)
    evidence = list(original)
    alternatives = {}
    promoted = set()
    for rank, (beam, slots) in enumerate(zip(beams, positions, strict=True)):
        included = [(word, slot) for word, slot in zip(beam.words, slots, strict=True)
                    if site.lo <= slot <= site.hi]
        words = [word for word, _ in included]
        key = tuple(word.key for word in words)
        if key == original_key:
            continue
        if rank in site.ranks:
            promoted.add(key)
            evidence.extend(word for word, slot in included if slot % 2 == 0)
        if key not in alternatives:
            alternatives[key] = {"text": slice_text(beam, words), "supportCount": 0,
                                 "beamSize": beam_size, "deltaScore": top.score - beam.score}
        alternatives[key]["supportCount"] += beam.count

    choices = [item for key, item in alternatives.items() if key in promoted]
    if not original:
        index = site.lo // 2
        anchor = (top.words[index].start_char if index < len(top.words)
                  else top.words[-1].end_char if top.words else 0)
        char_start, char_end = anchor, anchor
        kind = "deletion"
    else:
        char_start, char_end = original[0].start_char, original[-1].end_char
        kind = ("low_confidence" if not choices else
                "insertion" if all(not alt["text"] for alt in choices) else "substitution")
    item = {
        "id": identifier, "kind": kind, "surfaceText": top.text[char_start:char_end],
        "alternatives": choices, "wordConfidence": minimum_confidence(original),
        "triggerReasons": sorted(site.reasons), "startChar": char_start, "endChar": char_end,
        "startMs": min(word.start_ms for word in evidence), "endMs": max(word.end_ms for word in evidence),
        "status": "open",
    }
    if not original:
        item["neighborConfidence"] = minimum_confidence(top.words[max(0, index - 1):index + 1])
    return item


def refine_segment(event, hypotheses, frame_indices, config):
    if len(hypotheses) > config["beamSize"]:
        raise ValueError("Beam maior que o configurado.")
    bounds = event["startedAtMs"], event["endedAtMs"]
    beams = ranked_beams(hypotheses, frame_indices, bounds)
    top = beams[0]
    sites, positions = collect_sites(top, beams[1:], config)
    uncertainties = [
        uncertainty(site, top, beams[1:], positions, len(hypotheses), f"u_{event['segmentId']}_{index}")
        for index, site in enumerate(sites)
    ]
    return {**event, "kind": "refined", "revision": event["revision"] + 1,
            "text": top.text, "uncertainties": uncertainties}
