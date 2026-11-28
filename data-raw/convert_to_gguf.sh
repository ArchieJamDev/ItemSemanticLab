#!/usr/bin/env bash
# Converts sentence-transformers models to GGUF (f16) with llama.cpp's converter.
# Usage: data-raw/convert_to_gguf.sh <out_dir> <hf_id> [<hf_id> ...]
set -euo pipefail
out="$1"; shift
mkdir -p "$out"
for id in "$@"; do
  name="${id##*/}"
  python -c "from huggingface_hub import snapshot_download as s; s('$id', local_dir='hf/$name')"
  python llama.cpp/convert_hf_to_gguf.py "hf/$name" --outtype f16 --outfile "$out/$name-f16.gguf"
done
ls -la "$out"
