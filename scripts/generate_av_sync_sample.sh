#!/usr/bin/env bash
# Original synthetic audiovisual timing signal; requires FFmpeg with libx264.
set -euo pipefail
cd "$(dirname "$0")/.."
ffmpeg -hide_banner -loglevel error -y \
  -f lavfi -i "color=c=0x101010:s=640x360:r=60:d=30,drawbox=x=240:y=100:w=160:h=160:color=white:t=fill:enable='lt(mod(t,2),0.1)'" \
  -f lavfi -i "aevalsrc=0.12*sin(2*PI*1000*t)*lt(mod(t\,2)\,0.1)|0.12*sin(2*PI*1000*t)*lt(mod(t\,2)\,0.1)|0.08*sin(2*PI*1000*t)*lt(mod(t\,2)\,0.1)|0|0|0:s=48000:d=30:c=5.1" \
  -c:v libx264 -preset fast -crf 26 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart assets/powerplay_av_sync.mp4
