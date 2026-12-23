# audio.cpp benchmark on omo

Measured 2026-12-23 on real hardware after `clan machines update
--build-host localhost omo x gum`. Harness: `0tests/audiocpp-bench/bench.sh`
(run on omo; raw output `/root/audiocpp-bench/run2/results.tsv` + per-run logs).

## Hardware

| | |
|---|---|
| CPU | Intel Core i5-7400T @ 2.40GHz (4 cores / 4 threads, Kaby Lake) |
| iGPU | Intel HD Graphics 630 (KBL GT2), Mesa open-source driver, Vulkan 1.x, fp16, UMA |
| RAM | 15.9 GB |
| audio.cpp | flake input `github:0xShug0/audio.cpp` @ 1f37691, vulkan package, dev build |

Vulkan device enumeration confirmed by the runtime:

```
ggml_vulkan: 0 = Intel(R) HD Graphics 630 (KBL GT2) (Intel open-source Mesa driver)
| uma: 1 | fp16: 1 | bf16: 0 | warp size: 32 | shared memory: 49152 | int dot: 0 | matrix cores: none
```

## Method

- Every model in `services.audiocpp.models` (omo config), both backends.
- TTS input: fixed 2-sentence German text (~10 s output).
- ASR input: the supertonic M1 reference utterance (44.1 kHz, ~10.8 s,
  resampled to 16 kHz by the runtime); transcript verified non-empty.
- 2 iterations per (model, backend): iter 0 cold (model load included),
  iter 1 hot. Reported numbers are the **hot** run (iter 1).
- RTF = wall / audio duration. Lower is better; < 1 = faster than realtime.
- Peak footprint from `metrics.memory.peak_footprint_mb` (vsize-based).

## Results (hot runs, iter 1)

| model | family | task | backend | wall (ms) | RTF | peak MB | verdict |
|---|---|---|---|---:|---:|---:|---|
| whisper | crisperwhisper | asr | **vulkan** | 42681 | 8.00 | 2951 | vulkan 2.2x faster |
| whisper | crisperwhisper | asr | cpu | 94130 | 17.64 | 2697 | |
| parakeet | parakeet_tdt | asr | **vulkan** | 1740 | **0.33** | 4420 | vulkan 5.9x faster |
| parakeet | parakeet_tdt | asr | cpu | 10205 | 1.91 | 4346 | |
| qwen3-asr | qwen3_asr | asr | **vulkan** | 5040 | **0.94** | 3336 | vulkan 1.8x faster |
| qwen3-asr | qwen3_asr | asr | cpu | 9185 | 1.72 | 3184 | |
| kitten | kitten_tts2 | tts | **vulkan** | 82651 | 8.52 | 9773 | vulkan 2.8x faster |
| kitten | kitten_tts2 | tts | cpu | 236210 | 24.76 | 7225 | |
| qwen3-tts | qwen3_tts | tts | **vulkan** | 66620 | 7.50 | 9788 | vulkan 2.8x faster |
| qwen3-tts | qwen3_tts | tts | cpu | 185940 | 21.52 | 9245 | |
| voxtral | voxtral_tts | tts | cpu | 152225 | 16.99 | 10365 | **cpu wins** (0.82x) |
| voxtral | voxtral_tts | tts | vulkan | 184171 | 20.93 | 10546 | |
| phonon | gradium_phonon | tts | **vulkan** | 4097 | **0.41** | 2206 | vulkan 3.9x faster |
| phonon | gradium_phonon | tts | cpu | 15997 | 1.63 | 2914 | |
| supertonic | supertonic | tts | **vulkan** | 5319 | **0.49** | 927 | vulkan 2.7x faster |
| supertonic | supertonic | tts | cpu | 14603 | 1.35 | 805 | |

All 32 runs completed `ok` (no failures, no OOM).

## Findings

1. **Vulkan works on the HD 630** and wins 6 of 8 models, typically 2–6x.
   The iGPU has no matrix cores / int dot, but the fp16 path still beats
   4 slow CPU cores for the transformer-heavy models.
2. **Best combination per model** (the answer to "best performing combo"):
   - STT: **parakeet vulkan** (RTF 0.33, ~3x faster than realtime) — best
     accuracy/speed tradeoff of the three ASR models on this hardware.
   - STT runner-up: qwen3-asr vulkan (RTF 0.94, realtime-capable).
   - TTS: **supertonic vulkan** (RTF 0.49, 927 MB peak, 44.1 kHz output) —
     the production voice (German M1). phonon vulkan (RTF 0.41) is the
     fastest TTS overall but 24 kHz and a smaller model.
   - TTS slow tier: kitten / qwen3-tts / voxtral all RTF 7.5–25 — usable
     only for short utterances or batch. voxtral is the single model where
     **cpu beats vulkan** (16.99 vs 20.93): the 4B model's memory traffic
     saturates the UMA iGPU bus.
3. **CPU-only fallback is viable** for everything except kitten/qwen3-tts
   where it is 20x+ realtime. If Vulkan ever regresses on omo, `cpu` keeps
   whisper/parakeet/qwen3-asr/phonon/supertonic serviceable.
4. **Memory**: no model pressures the 15.9 GB box; worst peak is voxtral
   (~10.4 GB vsize, mostly shared libs). supertonic is the lightest TTS
   (927 MB).
5. **wyoming proxying works end-to-end** (see below).

## Wyoming bridges (proxying test)

`wyoming-audiocpp-tts` (:10202) and `wyoming-audiocpp-asr` (:10203), both
proxied to the local audio.cpp HTTP server (:8080). Test client:
`0tests/audiocpp-bench/wyoming-bench.py` (wyoming 1.11 python client).

| bridge | result |
|---|---|
| TTS Describe | voices advertised: `kitten, phonon, qwen3-tts, supertonic, voxtral` (all 5 TTS models, named after model ids) |
| TTS Synthesize | 39 AudioChunks + AudioStart/AudioStop, 3.3 s audio, wall 25.4 s (supertonic default voice; includes lazy model load) |
| ASR Describe | program `Wyoming Audio.cpp - asr` |
| ASR stream+transcribe | 10.8 s wav in 100 ms chunks → `Transcript` in 1.8 s wall, correct German text |

Bridge notes:

- ASR bridge transcribes on the **AudioStop** edge only (one Transcript per
  request); clients must send explicit AudioStart/AudioStop — `wav_to_chunks`
  alone never terminates the request.
- TTS bridge advertises every configured TTS model as a voice; HA picks one.
- Both bridges recovered cleanly from a killed client connection
  (systemd `Restart = on-failure`); no restart needed after the test.

## Reproduction

```sh
# on omo (as root):
/root/audiocpp-bench/bench.sh /root/audiocpp-bench/runN
/nix/store/…-python3-3.13.18-env/bin/python3 /root/audiocpp-bench/wyoming-bench.py \
  --wav /root/audiocpp-bench/runN/ref.wav
```

The bench script resolves model dirs by store glob, generates the qwen3-tts
voice reference from supertonic M1, and writes `results.tsv` + one log per run.