#!/usr/bin/env python3
"""Minimal Wyoming STT client used by the Parakeet VM test.

Connects to the server, asks it to describe itself (must advertise ASR),
streams a German wav and asserts a non-empty Transcribed event comes back.
Exits non-zero on any failure.
"""
import argparse
import asyncio

from wyoming.audio import wav_to_chunks
from wyoming.asr import Transcribed
from wyoming.client import AsyncClient
from wyoming.info import Describe, Info


async def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("uri")
    parser.add_argument("wav")
    args = parser.parse_args()

    async with AsyncClient.from_uri(args.uri) as client:
        # Describe -> Info
        await client.write_event(Describe().event())
        info = None
        while True:
            event = await client.read_event()
            if event is None:
                raise SystemExit("connection closed before Info")
            if Info.is_type(event.type):
                info = Info.from_event(event)
                break
        assert info.asr, "server advertised no asr programs"
        programs = [p.name for p in info.asr]
        print(f"info OK: programs={programs}", flush=True)

        # Stream the wav, then collect events until Transcribed.
        for event in wav_to_chunks(args.wav):
            await client.write_event(event.event())
        await client.wait_until_listening()

        text = None
        while True:
            event = await client.read_event()
            if event is None:
                raise SystemExit("connection closed before Transcribed")
            if Transcribed.is_type(event.type):
                text = Transcribed.from_event(event).text
                break

        assert text is not None and text.strip(), f"empty transcript: {text!r}"
        print(f"transcribe OK: text={text.strip()}", flush=True)


asyncio.run(main())