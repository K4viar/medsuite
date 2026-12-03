from collections import defaultdict, deque
from contextlib import contextmanager
import json
from threading import Condition

FRAME_MS = 80
MAX_SEGMENT_FRAMES = 90_000 // FRAME_MS


class GpuScheduler:
    def __init__(self):
        self.condition = Condition()
        self.streaming_ready = 0
        self.busy = False

    def streaming(self):
        return _GpuLease(self, True)

    def refinement(self):
        return _GpuLease(self, False)


class _GpuLease:
    def __init__(self, gpu, streaming):
        self.gpu = gpu
        self.streaming = streaming
        self.state = "waiting"
        if streaming:
            with gpu.condition:
                gpu.streaming_ready += 1

    def cancel(self):
        with self.gpu.condition:
            if self.state != "waiting":
                return
            if self.streaming:
                self.gpu.streaming_ready -= 1
            self.state = "cancelled"
            self.gpu.condition.notify_all()

    def __enter__(self):
        with self.gpu.condition:
            self.gpu.condition.wait_for(
                lambda: self.state != "waiting" or
                (not self.gpu.busy and (self.streaming or self.gpu.streaming_ready == 0))
            )
            if self.state != "waiting":
                raise RuntimeError("Agendamento da GPU encerrado.")
            self.gpu.busy = True
            self.state = "running"
            if self.streaming:
                self.gpu.streaming_ready -= 1

    def __exit__(self, *_):
        with self.gpu.condition:
            self.gpu.busy = False
            self.state = "released"
            self.gpu.condition.notify_all()


class EncoderFrames:
    def __init__(self):
        self.blocks = defaultdict(deque)
        self.evicted_before = {}
        self.lost_before = 0

    @property
    def frame_count(self):
        return sum(chunk.shape[-1] for blocks in self.blocks.values() for _, chunk in blocks)

    def _discard(self, speaker, before):
        blocks = self.blocks[speaker]
        last_removed = 0
        while blocks and blocks[0][0] < before:
            origin, chunk = blocks.popleft()
            end = origin + chunk.shape[-1]
            last_removed = min(before, end)
            if end > before:
                blocks.appendleft((before, chunk[:, before - origin:].clone()))
        return last_removed

    def append(self, speaker, origin, tensor):
        import torch

        if not tensor.shape[-1]:
            return
        self.blocks[speaker].append((origin, tensor.detach().to(
            device="cpu", dtype=torch.bfloat16, copy=True, memory_format=torch.contiguous_format,
        )))
        removed = self._discard(speaker, origin + tensor.shape[-1] - MAX_SEGMENT_FRAMES)
        if removed:
            self.evicted_before[speaker] = removed

    def take(self, speaker, start_ms, end_ms):
        import torch

        first = (start_ms + FRAME_MS - 1) // FRAME_MS
        stop = (end_ms + FRAME_MS - 1) // FRAME_MS
        pieces = []
        indices = []
        if first >= max(self.evicted_before.get(speaker, 0), self.lost_before):
            for origin, chunk in self.blocks[speaker]:
                start = max(first, origin)
                end = min(stop, origin + chunk.shape[-1])
                if start < end:
                    pieces.append(chunk[:, start - origin:end - origin])
                    indices.extend(range(start, end))
        self._discard(speaker, stop)
        return (torch.cat(pieces, dim=-1) if pieces else None), tuple(indices)

    def clear(self):
        self.blocks.clear()
        self.evicted_before.clear()
        self.lost_before = 0

    def invalidate(self, stop):
        self.clear()
        self.lost_before = stop


@contextmanager
def replace_method(instance, name, method):
    saved = vars(instance).get(name)
    setattr(instance, name, method)
    try:
        yield
    finally:
        if saved is None:
            delattr(instance, name)
        else:
            setattr(instance, name, saved)


@contextmanager
def capture_encoder(streamer, bank, origin, available_frames):
    manager = streamer.instance_manager
    decoder = streamer.asr_model.decoding
    select = manager.get_active_speakers_info
    decode = decoder.rnnt_decoder_predictions_tensor
    active = []

    def select_speakers(active_speakers, **kwargs):
        active[:] = active_speakers[0]
        return select(active_speakers=active_speakers, **kwargs)

    def decode_and_capture(encoder_output, encoded_lengths, **kwargs):
        try:
            for speaker, row, length in zip(active, encoder_output, encoded_lengths.tolist(), strict=True):
                bank.append(speaker, origin, row[:, :min(length, available_frames)])
        except Exception as error:
            bank.invalidate(origin + min(encoder_output.shape[-1], available_frames))
            print(json.dumps({"type": "nemotron.refinement_error", "stage": "capture", "error": type(error).__name__}), flush=True)
        return decode(encoder_output=encoder_output, encoded_lengths=encoded_lengths, **kwargs)

    with replace_method(manager, "get_active_speakers_info", select_speakers), replace_method(
        decoder, "rnnt_decoder_predictions_tensor", decode_and_capture,
    ):
        yield
