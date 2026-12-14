"""Original offline timing signal. Video and PCM share one integer frame clock.

Requires Pillow, FFmpeg (libx264), and DejaVu Sans fonts.
The 4-second cycle has a tone from 2.000 through 2.300 seconds.
"""
import argparse
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FPS = 60
WIDTH, HEIGHT = 960, 360
PERIOD_FRAMES = 240
CYCLES = 6
CENTER_FRAME = 120
TONE_FRAMES = 18
SAMPLE_RATE = 48000
CENTER_X = 480
PIXELS_PER_FRAME = 3.5
RULER_Y = 194
MARKER_COLOR = (250, 204, 91)
ZONE_COLOR = (38, 90, 78)


def font(size, bold=False):
    return ImageFont.truetype("DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf", size)


def build_background():
    image = Image.new("RGB", (WIDTH, HEIGHT), (15, 22, 34))
    draw = ImageDraw.Draw(image)
    draw.text((480, 24), "A/V SYNC  •  TIMING RULER", font=font(27, True), fill="#E5EDF9", anchor="mt")
    draw.text((480, 66), "Listen for the start and end of the tone as the marker moves.", font=font(20),
              fill="#C2D3E7", anchor="mt")
    draw.text((170, 101), "AUDIO EARLY", font=font(23, True), fill="#AFC9EF", anchor="mt")
    draw.text((790, 101), "AUDIO LATE", font=font(23, True), fill="#AFC9EF", anchor="mt")
    draw.rectangle((CENTER_X, 151, CENTER_X + round(TONE_FRAMES * PIXELS_PER_FRAME), 231), fill=ZONE_COLOR)
    draw.line((60, RULER_Y, 900, RULER_Y), fill="#8E9EB7", width=3)
    # Ticks represent 100 ms; the 500 ms labels are intentionally uncluttered.
    for ms in range(-2000, 2001, 100):
        x = round(CENTER_X + ms * FPS * PIXELS_PER_FRAME / 1000)
        length = 18 if ms % 500 == 0 else 8
        draw.line((x, RULER_Y - length, x, RULER_Y + length), fill="#C7D6E8", width=2)
        if ms and ms % 500 == 0:
            draw.text((x, 241), f"{ms:+d}", font=font(17), fill="#C7D6E8", anchor="mt")
    draw.line((CENTER_X, 143, CENTER_X, 231), fill="#FFFFFF", width=4)
    draw.line((CENTER_X + 63, 151, CENTER_X + 63, 231), fill="#87D8BC", width=3)
    draw.text((CENTER_X, 241), "0", font=font(23, True), fill="#FFFFFF", anchor="mt")
    draw.text((480, 289), "START at 0 ms  •  STOP at the green zone's right edge", font=font(22, True),
              fill="#B8F0DC", anchor="mt")
    draw.text((480, 324), "Each small tick = 100 ms", font=font(18), fill="#C2D3E7", anchor="mt")
    return image


def frame(background, index):
    phase = index % PERIOD_FRAMES
    x = round(CENTER_X + (phase - CENTER_FRAME) * PIXELS_PER_FRAME)
    image = background.copy()
    draw = ImageDraw.Draw(image)
    # A continuously visible cursor, with a local pointer that never flashes off.
    draw.line((x, 143, x, 230), fill=MARKER_COLOR, width=5)
    draw.polygon(((x, 141), (x - 9, 127), (x + 9, 127)), fill=MARKER_COLOR)
    return image


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    duration = PERIOD_FRAMES * CYCLES // FPS
    # 5.1 AAC: FL, FR and FC contain identical modest-volume tones (LFE and
    # rear channels silent). A 4 ms attack/release avoids clicks. Sample times
    # use the same period and interval as the frame clock.
    phase = "mod(t,4)-2"
    gate = f"max(0,min(1,min(({phase})/0.004,(0.3-({phase}))/0.004)))"
    tone = f"sin(2*PI*800*t)*{gate}"
    source = f"aevalsrc=exprs='0.12*{tone}|0.12*{tone}|0.08*{tone}|0|0|0':s={SAMPLE_RATE}:d={duration}:c=5.1"
    command = [
        "ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{WIDTH}x{HEIGHT}", "-r", str(FPS), "-i", "-",
        "-f", "lavfi", "-i", source,
        "-c:v", "libx264", "-preset", "fast", "-crf", "28", "-pix_fmt", "yuv420p",
        "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-shortest", str(args.output),
    ]
    background = build_background()
    with subprocess.Popen(command, stdin=subprocess.PIPE) as process:
        assert process.stdin is not None
        # Render frames directly into FFmpeg; never hold the entire clip in memory.
        for _ in range(CYCLES):
            for index in range(PERIOD_FRAMES):
                process.stdin.write(frame(background, index).tobytes())
        process.stdin.close()
        if process.wait():
            raise SystemExit("FFmpeg failed")


if __name__ == "__main__":
    main()
