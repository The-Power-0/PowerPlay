"""PowerPlay Auto Sync v2 reference. Shared integer video/audio clock."""
import argparse
import math
import subprocess
import tempfile
import wave
from array import array
from pathlib import Path

FPS = 60
WIDTH, HEIGHT = 960, 540
SAMPLE_RATE = 48000
DURATION = 30
PULSE_FRAMES = 12
# Non-repeating signature, including across the loop boundary. PowerLink v2
# matches this exact protocol against each recording stream independently.
EVENT_FRAMES = (60, 141, 264, 360, 510, 618, 690, 831, 942, 1026,
                1170, 1260, 1392, 1494, 1656, 1740)
FREQUENCIES = (800, 1400)


def font(size):
    from PIL import ImageFont
    return ImageFont.truetype("DejaVuSans-Bold.ttf", size)


def build_background():
    from PIL import Image, ImageDraw
    image = Image.new("RGB", (WIDTH, HEIGHT), (0, 0, 0))
    draw = ImageDraw.Draw(image)
    # Closed fiducial with a thick border and dark moat. Keep the signal in
    # the middle; edge glow, UI text and ambient lighting are outside it.
    draw.rectangle((48, 48, 911, 491), outline="white", width=27)
    draw.text((480, 91), "POWERPLAY  •  AUTO SYNC 2", font=font(26), fill="white", anchor="mt")
    draw.text((480, 437), "Record the entire white outline + sound", font=font(21),
              fill="white", anchor="mt")
    return image


def frame(background, index):
    from PIL import ImageDraw
    image = background.copy()
    draw = ImageDraw.Draw(image)
    if any(start <= index < start + PULSE_FRAMES for start in EVENT_FRAMES):
        draw.rectangle((240, 160, 719, 379), fill="white")
    return image


def write_audio(path):
    # 5.1 PCM is subsequently encoded to AAC. FL/FR/FC are in phase, with
    # silent rear/LFE channels, so the normal PCM/Pro Logic pipeline is tested.
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(6)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        pulse = array("h")
        count = PULSE_FRAMES * SAMPLE_RATE // FPS
        for i in range(count):
            ramp = min(1, i/192, (count-1-i)/192)
            value = round(32767 * .10 * ramp *
                          sum(math.sin(2*math.pi*f*i/SAMPLE_RATE) for f in FREQUENCIES))
            pulse.extend((value, value, round(value*.65), 0, 0, 0))
        import sys
        if sys.byteorder != "little":
            pulse.byteswap()
        cursor = 0
        for event in EVENT_FRAMES:
            start = event*SAMPLE_RATE//FPS
            wav.writeframesraw(bytes((start-cursor)*12))
            wav.writeframesraw(pulse.tobytes())
            cursor = start+count
        wav.writeframesraw(bytes((DURATION*SAMPLE_RATE-cursor)*12))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        audio = Path(folder)/"reference.wav"
        write_audio(audio)
        command = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
                   "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{WIDTH}x{HEIGHT}",
                   "-r", str(FPS), "-i", "-", "-channel_layout", "5.1", "-i", str(audio),
                   "-c:v", "libx264", "-preset", "fast", "-crf", "27", "-pix_fmt", "yuv420p",
                   "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart",
                   "-shortest", str(args.output)]
        background = build_background()
        dark, bright = frame(background, 0).tobytes(), frame(background, EVENT_FRAMES[0]).tobytes()
        with subprocess.Popen(command, stdin=subprocess.PIPE) as process:
            assert process.stdin is not None
            for index in range(FPS*DURATION):
                process.stdin.write(bright if any(start <= index < start+PULSE_FRAMES for start in EVENT_FRAMES) else dark)
            process.stdin.close()
            if process.wait():
                raise SystemExit("FFmpeg failed")


if __name__ == "__main__":
    main()
