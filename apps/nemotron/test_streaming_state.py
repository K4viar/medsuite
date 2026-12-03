from concurrent.futures import ThreadPoolExecutor
from threading import Event
import unittest

import torch

from streaming_state import EncoderFrames, GpuScheduler


class StreamingStateTests(unittest.TestCase):
    def test_absolute_intervals_keep_gaps_and_release_only_the_closed_speaker(self):
        cache = EncoderFrames()
        for speaker, start, values in [(0, 0, [1, 2, 3]), (1, 2, [9]), (0, 5, [6, 7, 8])]:
            row = torch.tensor([values], dtype=torch.float32).expand(1024, -1)
            cache.append(speaker, start, row)
        data, indices = cache.take(0, 81, 481)
        self.assertEqual(indices, (2, 5, 6))
        self.assertEqual(data[0].tolist(), [3, 6, 7])
        self.assertEqual(data.dtype, torch.bfloat16)
        self.assertEqual(cache.frame_count, 2)
        self.assertEqual(cache.take(1, 160, 240)[1], (2,))
        self.assertEqual(cache.take(0, 560, 640)[1], (7,))
        self.assertEqual(cache.frame_count, 0)

    def test_a_speaker_with_no_pauses_cannot_hold_more_than_ninety_seconds(self):
        cache = EncoderFrames()
        chunk = torch.ones(1024, 12, dtype=torch.float32)
        for start in range(0, 12_000, 12):
            cache.append(0, start, chunk)
            self.assertLessEqual(cache.frame_count, 1125)
        self.assertEqual(cache.frame_count, 1125)
        self.assertEqual(cache.take(0, 0, 960_000), (None, ()))
        self.assertEqual(cache.frame_count, 0)

    def test_a_ready_stream_gets_the_gpu_before_waiting_refinement(self):
        gpu = GpuScheduler()
        waiting = Event()
        order = []

        def refine():
            waiting.set()
            with gpu.refinement():
                order.append("refinement")

        def stream(reservation):
            with reservation:
                order.append("stream")

        with ThreadPoolExecutor(max_workers=2) as workers:
            with gpu.refinement():
                slow = workers.submit(refine)
                self.assertTrue(waiting.wait(2))
                ready = gpu.streaming()
                fast = workers.submit(stream, ready)
            slow.result(timeout=2)
            fast.result(timeout=2)
        self.assertEqual(order, ["stream", "refinement"])
