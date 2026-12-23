#!/usr/bin/env bash
# audio.cpp model benchmark for omo: every STT/TTS model in the omo config,
# both backends (vulkan = Intel HD 630 iGPU, cpu), via audiocpp_cli.
#
# Usage: bench.sh <outdir>
# Produces one TSV line per (model, backend, iteration) in <outdir>/results.tsv
# plus per-run logs. Iteration 0 is the cold/warmup run (model load included),
# iterations 1+ are hot.
set -euo pipefail

outdir="${1:?usage: bench.sh <outdir>}"
mkdir -p "$outdir"
results="$outdir/results.tsv"

AC=$(ls -d /nix/store/*-audio.cpp-*/bin/audiocpp_cli | head -1)
SPECS=$(ls -d /nix/store/*-audio.cpp-*/model_specs | head -1)

# name|family|task|store-dir-glob|extra args
runs=(
  "whisper|crisperwhisper|asr|whisper-large-v3-turbo-q8_0-main|--language de"
  "parakeet|parakeet_tdt|asr|parakeet-tdt-0.6b-v3-q8_0-main|"
  "qwen3-asr|qwen3_asr|asr|qwen3-asr-0.6b-q8_0-main|--language de"
  "kitten|kitten_tts2|tts|kitten-tts2-q8-v2-multilingual-main|"
  "qwen3-tts|qwen3_tts|tts|qwen3-tts-1.7b-base-q8_0-main|--language de --voice-ref __REF__ --reference-text __REFTXT__"
  "voxtral|voxtral_tts|tts|voxtral-4b-tts-2603-q8_0-main|--voice-id de_male"
  "phonon|gradium_phonon|tts|phonon-40m-multilingual-q8_0-main|--load-option language=german"
  "supertonic|supertonic|tts|supertonic-3-q8_0-main|--language de --voice-id M1"
)

model_path() {
  local glob="$1"
  ls -d /nix/store/*-"$glob" 2>/dev/null | head -1
}

# STT input: use the supertonic voice reference when present, else a tone.
make_stt_input() {
  local wav="$outdir/stt-input.wav"
  if [ -f "$outdir/ref.wav" ]; then
    cp "$outdir/ref.wav" "$wav"
  elif [ ! -f "$wav" ]; then
    ffmpeg -y -f lavfi -i "sine=frequency=300:duration=4" -ar 16000 -ac 1 "$wav" 2>/dev/null
  fi
  echo "$wav"
}

printf 'model\tbackend\tfamily\ttask\titer\twall_ms\trtf\taudio_ms\tsample_rate\tppeak_mb\tstatus\n' > "$results"

run_one() {
  local name="$1" family="$2" task="$3" glob="$4" extra="$5" backend="$6" iter="$7" input="$8"
  local mp log
  mp=$(model_path "$glob")
  if [ -z "$mp" ]; then
    printf '%s\t%s\t%s\t%s\t%s\t\t\t\t\t\tNO-MODEL\n' "$name" "$backend" "$family" "$task" "$iter" >> "$results"
    return
  fi
  log="$outdir/$name-$backend-$iter.log"
  local args=(--task "$task" --family "$family" --model "$mp" --backend "$backend"
    --model-spec-override "$SPECS" --metrics --out "$outdir/$name-$backend-$iter.wav")
  # shellcheck disable=SC2206
  local extra_arr=(); [ -n "$extra" ] && IFS=' ' read -r -a extra_arr <<< "$extra"
  # expand __REF__ / __REFTXT__ placeholders for voice-clone models
  local i expanded=()
  for i in "${!extra_arr[@]}"; do
    local v="${extra_arr[$i]}"
    v="${v//__REF__/$outdir/ref.wav}"
    v="${v//__REFTXT__/$(head -1 "$outdir/tts.txt")}"
    expanded+=("$v")
  done
  if [ "$task" = "asr" ]; then
    args+=(--audio "$input" "${expanded[@]}")
  else
    args+=(--text "$(cat "$outdir/tts.txt")" "${expanded[@]}")
  fi
  local rc=0
  "$AC" "${args[@]}" > "$log" 2>&1 || rc=$?
  local wall rt ad sr pk
  wall=$(grep -oP 'metrics\.wall_ms=\K[0-9.]+' "$log" | tail -1)
  rt=$(grep -oP 'metrics\.rtf=\K[0-9.]+' "$log" | tail -1)
  ad=$(grep -oP 'metrics\.audio_duration_ms=\K[0-9.]+' "$log" | tail -1)
  sr=$(grep -oP 'metrics\.sample_rate=\K[0-9]+' "$log" | tail -1)
  pk=$(grep -oP 'metrics\.memory\.peak_footprint_mb=\K[0-9.]+' "$log" | tail -1)
  local st=ok; [ "$rc" -ne 0 ] && st="rc=$rc"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$name" "$backend" "$family" "$task" "$iter" "${wall:-}" "${rt:-}" "${ad:-}" "${sr:-}" "${pk:-}" "$st" >> "$results"
  echo "done $name/$backend/$iter: wall=${wall:-?}ms rtf=${rt:-?} $st"
}

# tts.txt fixture
cat > "$outdir/tts.txt" <<'EOF'
Die Sprachsynthese auf dem Intel HD Graphics 630 funktioniert.
Das ist ein deutscher Satz mit Umlauten, Zahlen 42 und einem Komma.
EOF

# Voice reference for qwen3-tts (voice-clone model): supertonic M1 output.
if [ ! -f "$outdir/ref.wav" ]; then
  SUPGLOB=$(model_path "supertonic-3-q8_0-main")
  "$AC" --task tts --family supertonic --model "$SUPGLOB" --backend cpu \
    --model-spec-override "$SPECS" --text "$(head -1 "$outdir/tts.txt")" \
    --language de --voice-id M1 --out "$outdir/ref.wav" > "$outdir/ref.log" 2>&1 || true
fi

stt_input=$(make_stt_input)

for backend in vulkan cpu; do
  for spec in "${runs[@]}"; do
    IFS='|' read -r name family task glob extra <<< "$spec"
    # cold run first, then one hot run for stability
    run_one "$name" "$family" "$task" "$glob" "$extra" "$backend" 0 "$stt_input"
    run_one "$name" "$family" "$task" "$glob" "$extra" "$backend" 1 "$stt_input"
  done
done

echo "RESULTS:"
column -t -s $'\t' "$results"