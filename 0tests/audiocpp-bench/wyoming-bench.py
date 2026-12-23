#!/usr/bin/env python3
"""Wyoming bridge proxying test: TTS (10202) + ASR (10203) against the
deployed wyoming-audiocpp bridges on omo. Reports wall time + RTF per
synthesize/transcribe round trip through the bridge."""
import argparse
import asyncio
import time
import wave

from wyoming.audio import AudioChunk, AudioStart, AudioStop
from wyoming.asr import Transcript
from wyoming.client import AsyncClient
from wyoming.info import Describe, Info
from wyoming.tts import Synthesize


async def tts(uri: str, text: str) -> dict:
    async with AsyncClient.from_uri(uri) as client:
        await client.write_event(Describe().event())
        info = None
        while True:
            event = await client.read_event()
            if event is None:
                raise SystemExit("tts: closed before Info")
            if Info.is_type(event.type):
                info = Info.from_event(event)
                break
        voices = [v.name for v in info.tts[0].voices]
        t0 = time.monotonic()
        await client.write_event(Synthesize(text=text).event())
        pcm = bytearray()
        chunks = 0
        rate = None
        while True:
            event = await client.read_event()
            if event is None:
                break
            if AudioStart.is_type(event.type):
                rate = AudioStart.from_event(event).rate
            elif AudioChunk.is_type(event.type):
                chunks += 1
                pcm.extend(AudioChunk.from_event(event).audio)
            elif AudioStop.is_type(event.type):
                break
        t1 = time.monotonic()
        assert chunks >= 1 and rate, "no audio from bridge"
        dur_s = len(pcm) / 2 / rate
        return {"voices": voices, "wall": t1 - t0, "audio_s": dur_s,
                "rtf": (t1 - t0) / dur_s, "chunks": chunks}


async def asr(uri: str, wav: str) -> dict:
    async with AsyncClient.from_uri(uri) as client:
        await client.write_event(Describe().event())
        info = None
        while True:
            event = await client.read_event()
            if event is None:
                raise SystemExit("asr: closed before Info")
            if Info.is_type(event.type):
                info = Info.from_event(event)
                break
        programs = [p.name for p in info.asr]
        t0 = time.monotonic()
        with wave.open(wav, "rb") as wf:
            rate, ch, sw = wf.getframerate(), wf.getnchannels(), wf.getsampwidth()
            pcm = wf.readframes(wf.getnframes())
            await client.write_event(AudioStart(rate=rate, width=sw, channels=ch).event())
            step = rate * ch * sw // 10
            for i in range(0, len(pcm), step):
                await client.write_event(
                    AudioChunk(audio=pcm[i:i+step], rate=rate, width=sw, channels=ch).event()
                )
            await client.write_event(AudioStop().event())
        text = None
        while True:
            event = await client.read_event()
            if event is None:
                break
            if Transcript.is_type(event.type):
                text = Transcript.from_event(event).text
                break
        t1 = time.monotonic()
        assert text and text.strip(), f"empty transcript {text!r}"
        return {"programs": programs, "wall": t1 - t0, "text": text.strip()}


async def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--tts-uri", default="tcp://127.0.0.1:10202")
    ap.add_argument("--asr-uri", default="tcp://127.0.0.1:10203")
    ap.add_argument("--wav", required=True)
    ap.add_argument("--text", default="Hallo Welt, das ist ein Test der Wyoming Bruecke.")
    args = ap.parse_args()

    t = await tts(args.tts_uri, args.text)
    print(f"TTS  voices={t['voices']} wall={t['wall']:.2f}s audio={t['audio_s']:.2f}s rtf={t['rtf']:.3f} chunks={t['chunks']}")
    a = await asr(args.asr_uri, args.wav)
    print(f"ASR  programs={a['programs']} wall={a['wall']:.2f}s text={a['text']!r}")


asyncio.run(main())
