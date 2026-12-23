"""Validate decoded reference frames, timestamps and front-channel audio."""
import array
import json
import math
import subprocess
import sys
from pathlib import Path
from generate_av_sync_sample import DURATION, EVENT_FRAMES, FPS, PULSE_FRAMES, SAMPLE_RATE

ASSET = Path(__file__).resolve().parents[1] / "assets/powerplay_av_sync.mp4"


def run(*args):
    return subprocess.check_output(args)


def main():
    meta = json.loads(run("ffprobe", "-v", "error", "-show_streams", "-of", "json", str(ASSET)))
    video, audio = meta["streams"]
    assert video["codec_name"] == "h264"
    assert (video["width"], video["height"], video["r_frame_rate"]) == (960, 540, "60/1")
    assert audio["codec_name"] == "aac" and audio["channels"] == 6
    assert int(audio["sample_rate"]) == SAMPLE_RATE
    assert all(abs(float(s["start_time"])) < .001 for s in (audio, video))
    assert all(abs(float(s["duration"])-DURATION) < .025 for s in (video,audio))
    raw = run("ffmpeg","-v","error","-i",str(ASSET),"-map","0:v:0",
              "-vf","crop=16:16:472:262,scale=2:2,format=gray","-fps_mode","passthrough",
              "-f","rawvideo","-")
    assert len(raw) == DURATION*FPS*4
    for i in range(DURATION*FPS):
        lit = any(start <= i < start+PULSE_FRAMES for start in EVENT_FRAMES)
        assert (sum(raw[i*4:i*4+4])/4 > 180) == lit, i
    pcm = array.array("f")
    pcm.frombytes(run("ffmpeg","-v","error","-i",str(ASSET),"-map","0:a:0",
                      "-af","pan=mono|c0=FL","-f","f32le","-"))
    if sys.byteorder != "little":
        pcm.byteswap()
    assert len(pcm) >= DURATION*SAMPLE_RATE
    for start in EVENT_FRAMES:
        k = start*SAMPLE_RATE//FPS
        def rms(a,b):
            values=pcm[a:b]
            return math.sqrt(sum(v*v for v in values)/len(values))
        assert rms(k-960,k-480) < .012
        assert rms(k+480,k+960) > .045
        assert rms(k+PULSE_FRAMES*800+480,k+PULSE_FRAMES*800+960) < .012
    print("PASS: v2 reference: all 1800 frames and 16 dual-tone pulses share the media timeline")


if __name__ == "__main__":
    main()
