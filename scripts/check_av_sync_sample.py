"""Verify the committed timing reference, not a regenerated approximation.

Checks H.264/AAC PTS, all cursor positions and the actual decoded audio
envelope. No assumptions about the Fire TV/receiver's physical latency.
"""
import array
import json
import math
import subprocess
import sys
from pathlib import Path

ASSET = Path(__file__).resolve().parents[1] / "assets/powerplay_av_sync.mp4"


def run(*args):
    return subprocess.check_output(args)


def main():
    meta = json.loads(run("ffprobe", "-v", "error", "-show_streams", "-of", "json", str(ASSET)))
    video, audio = meta["streams"]
    assert video["codec_name"] == "h264"
    assert (video["width"], video["height"], video["r_frame_rate"]) == (960, 360, "60/1")
    assert audio["codec_name"] == "aac" and audio["channels"] == 6
    assert int(audio["sample_rate"]) == 48000
    assert all(abs(float(s["start_time"])) < 0.001 for s in (audio, video))
    assert all(abs(float(s["duration"]) - 24) < 0.02 for s in (audio, video))

    # Decode a horizontal strip where only the moving marker is gold.
    strip = run("ffmpeg", "-v", "error", "-i", str(ASSET), "-map", "0:v:0",
                "-vf", "format=rgb24,crop=960:2:0:166", "-pix_fmt", "rgb24", "-f", "rawvideo", "-")
    stride = 960 * 2 * 3
    assert len(strip) == 1440 * stride, len(strip)
    for frame in range(1440):
        row = strip[frame * stride:frame * stride + 960 * 3]
        yellow = [x for x in range(960) if row[x*3] > 180
                  and row[x*3+1] > 135 and row[x*3+2] < 150]
        assert yellow, f"Missing timing marker in frame {frame}"
        x = (min(yellow) + max(yellow)) / 2
        expected = 480 + (frame % 240 - 120) * 3.5
        assert abs(x - expected) <= 4, (frame, x, expected)

    # Decode the front-left channel alone so no cross-channel mix affects the
    # timing measurement. 10 ms RMS bins must match six sustained tone gates.
    raw = run("ffmpeg", "-v", "error", "-i", str(ASSET), "-map", "0:a:0",
              "-af", "pan=mono|c0=FL", "-f", "f32le", "-")
    samples = array.array("f")
    samples.frombytes(raw)
    if sys.byteorder != "little":
        samples.byteswap()
    assert len(samples) >= 24 * 48000
    for bin_index in range(2400):
        part = samples[bin_index*480:(bin_index+1)*480]
        rms = math.sqrt(sum(x*x for x in part) / 480)
        phase = bin_index % 400
        # Allow the two edge-adjacent bins for AAC ringing and ramp-up.
        if 201 <= phase <= 228:
            assert rms > 0.035, (bin_index, rms, "expected tone")
        elif phase < 199 or phase > 230:
            assert rms < 0.008, (bin_index, rms, "expected silence")
    print("PASS: 1440 decoded cursor frames, six aligned 300 ms tone windows, 60 fps, 5.1 AAC")


if __name__ == "__main__":
    main()
