import argparse
import asyncio
from contextlib import suppress
import hashlib
import json
import logging
import os
from pathlib import Path
import secrets
import sys
from time import perf_counter
from unittest.mock import patch

import torch
from websockets.asyncio.client import connect

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "apps" / "nemotron"))
import sidecar


def peak_mib():
    torch.cuda.synchronize()
    return {
        "allocatedMiB": torch.cuda.max_memory_allocated() / 2**20,
        "reservedMiB": torch.cuda.max_memory_reserved() / 2**20,
    }


async def replay(uri, token, pcm, pace):
    events = []
    async with connect(uri, additional_headers={"Authorization": f"Bearer {token}"}, proxy=None) as socket:
        if json.loads(await socket.recv()) != {"kind": "ready"}:
            raise RuntimeError("A sessão de transcrição não iniciou.")
        started = perf_counter()

        async def send():
            for offset in range(0, len(pcm), 8000):
                frame = pcm[offset:offset + 8000]
                deadline = started + (offset + len(frame)) / 32000 * pace
                await asyncio.sleep(max(0, deadline - perf_counter()))
                await socket.send(frame)
            await socket.send('{"type":"finish"}')

        async with asyncio.TaskGroup() as tasks:
            tasks.create_task(send())
            async with asyncio.timeout(len(pcm) / 32000 * pace + 180):
                async for message in socket:
                    arrived = (perf_counter() - started) * 1000
                    event = json.loads(message)
                    if event["kind"] != "interim":
                        events.append({"arrivedMs": arrived, "event": event})
                    if event["kind"] in ("error", "done"):
                        break
    return events


async def main(args):
    os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", WANDB_MODE="disabled")
    logging.disable(logging.CRITICAL)
    sources = Path(sidecar.__file__).parent
    hashes = {
        filename: hashlib.sha256((sources / filename).read_bytes()).hexdigest()
        for filename in ("sidecar.py", "streaming_state.py", "refinement_worker.py", "refinement.py")
    }
    print(json.dumps({"device": torch.cuda.get_device_name(), "sourceSha256": hashes}), file=sys.stderr, flush=True)
    models = sidecar.load_models(args.models / "nemotron-3.5-asr-streaming-0.6b",
                                 args.models / "Nemotron-3-Diarization")
    ready = asyncio.get_running_loop().create_future()
    token = secrets.token_urlsafe(32)
    previous = sidecar.write_status

    def status(kind, **fields):
        if kind == "nemotron.ready":
            ready.set_result(fields["port"])
        else:
            previous(kind, **fields)

    cases = []
    with patch.object(sidecar, "write_status", status):
        server = asyncio.create_task(sidecar.run_server(token, models))
        try:
            done, _ = await asyncio.wait((ready, server), timeout=120, return_when=asyncio.FIRST_COMPLETED)
            if server in done:
                await server
                raise RuntimeError("O sidecar encerrou antes da inicialização.")
            if ready not in done:
                raise TimeoutError("O sidecar não anunciou a porta em 120 segundos.")
            uri = f"ws://127.0.0.1:{ready.result()}/transcribe"
            startup = peak_mib()
            torch.cuda.reset_peak_memory_stats()
            for case_id in args.cases.split(","):
                pcm = (args.dataset / f"{case_id}_16k.pcm").read_bytes()
                events = await replay(uri, token, pcm, args.pace)
                cases.append({"caseId": case_id, "events": events})
                print(f"{case_id} {len(events)} eventos finais/refinados/controle", file=sys.stderr, flush=True)
            return {
                "device": torch.cuda.get_device_name(),
                "pace": args.pace,
                "sourceSha256": hashes,
                "startup": startup,
                "inference": peak_mib(),
                "cases": cases,
            }
        finally:
            server.cancel()
            with suppress(asyncio.CancelledError):
                await server


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--models", type=Path, required=True)
    parser.add_argument("--dataset", type=Path, required=True)
    parser.add_argument("--cases", required=True)
    parser.add_argument("--pace", type=float, required=True)
    parser.add_argument("--events", type=Path, required=True)
    options = parser.parse_args()
    report = asyncio.run(main(options))
    options.events.write_text(json.dumps(report, ensure_ascii=False) + "\n", encoding="utf-8")
