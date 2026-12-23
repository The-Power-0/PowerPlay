#!/usr/bin/env bash
# Generate PowerPlay's original Auto Sync 2 test media (Python 3 + Pillow, DejaVu Sans, FFmpeg).
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/generate_av_sync_sample.py assets/powerplay_av_sync.mp4

