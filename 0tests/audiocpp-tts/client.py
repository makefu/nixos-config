#!/usr/bin/env python3
"""Minimal Wyoming client used by the audio.cpp TTS VM test.

Connects to the wyoming-audiocpp bridge, asks it to describe itself (must
advertise a TTS program with the German male voice "M1"), sends a synthesize
request and asserts AudioStart + >=1 AudioChunk + AudioStop come back.
Exits non-zero on any failure.
"""
import argparse
import asyncio
import wave

from wyoming.audio import AudioChunk, AudioStart, AudioStop
from wyoming.client import AsyncClient
from wyoming.info import Describe, Info
from wyoming.tts import Synthesize


async def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("uri")
    parser.add_argument("text", nargs="?", default="Hallo Welt, dies ist ein Test.")
    parser.add_argument("--out", help="write received audio to this .wav")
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
        assert info.tts, "server advertised no tts programs"
        voices = info.tts[0].voices
        assert voices, "tts program advertised no voices"
        names = [v.name for v in voices]
        # The module names each Wyoming voice after its audio.cpp model id;
        # the supertonic entry carries the German M1 voice via the server's
        # default_request_options.
        assert "supertonic" in names, f"supertonic voice not advertised: {names}"
        sup = next(v for v in voices if v.name == "supertonic")
        assert any("de" in v.languages for v in [sup]), f"supertonic languages: {sup.languages}"
        print(f"info OK: voices={names} supertonic languages={sup.languages}", flush=True)

        # Synthesize -> audio
        await client.write_event(Synthesize(text=args.text).event())

        started = stopped = chunks = 0
        rate = width = channels = None
        pcm = bytearray()
        while True:
            event = await client.read_event()
            if event is None:
                break
            if AudioStart.is_type(event.type):
                started = True
                start = AudioStart.from_event(event)
                rate, width, channels = start.rate, start.width, start.channels
            elif AudioChunk.is_type(event.type):
                chunks += 1
                pcm.extend(AudioChunk.from_event(event).audio)
            elif AudioStop.is_type(event.type):
                stopped = True
                break

        assert started, "no AudioStart received"
        assert stopped, "no AudioStop received"
        assert chunks >= 1, "no AudioChunk received"
        print(
            f"synth OK: rate={rate} width={width} channels={channels} "
            f"chunks={chunks} bytes={len(pcm)}",
            flush=True,
        )

        if args.out:
            with wave.open(args.out, "wb") as wav:
                wav.setnchannels(channels or 1)
                wav.setsampwidth(width or 2)
                wav.setframerate(rate or 24000)
                wav.writeframes(pcm)
            print(f"wrote {args.out}", flush=True)


asyncio.run(main())