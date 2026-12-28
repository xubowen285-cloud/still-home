"""Build a replaceable PCM16 runtime bank and exercise the actual Godot mixer."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import wave

import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
OUT = HERE / "generated"
ENGINE = Path.home() / ".cache/huijia-3d/godot/Godot_v4.5.1-stable_win64_console.exe"


def build():
    OUT.mkdir(exist_ok=True)
    bank = json.loads((ROOT / "bank.json").read_text(encoding="utf-8-sig"))
    manifest = {"clips": {}, "house": json.loads((ROOT / "lab/house.json").read_text(encoding="utf-8-sig"))}
    for key, paths in bank.items():
        assert re.fullmatch("[a-zA-Z0-9_.-]+", key) and paths, key
        outputs = manifest["clips"][key] = []
        for i, rel in enumerate(paths):
            src = (ROOT / rel).resolve()
            assert src.is_relative_to(ROOT.resolve()) and src.suffix.lower() == ".wav", src
            rate, samples = wavfile.read(src)
            x = samples.astype(float)
            if samples.dtype.kind == "i":
                x /= 2**(8*samples.dtype.itemsize-1)
            elif samples.dtype == np.uint8:
                x = (x-128)/128
            if x.ndim == 2:
                x = x.mean(axis=1)
            if rate != 48000:
                x = resample_poly(x, 48000, rate)
            assert np.isfinite(x).all() and np.max(np.abs(x))>.0005, rel
            digest = hashlib.sha256(src.read_bytes()).hexdigest()
            rng = np.random.default_rng(int(digest[:16],16))
            pcm = np.clip(np.rint(x*32768 + rng.random(len(x))-rng.random(len(x))),-32768,32767)
            wav = OUT / f"{key}_{i+1:02}.wav"
            with wave.open(str(wav),"wb") as f:
                f.setparams((1,2,48000,0,"NONE","not compressed"))
                f.writeframes(pcm.astype("<i2").tobytes())
            outputs.append(wav.name)
    (OUT/"manifest.json").write_text(json.dumps(manifest,ensure_ascii=False),encoding="utf-8")
    print(f"{len(bank)} groups, {sum(map(len,bank.values()))} mono WAVs",flush=True)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--godot",type=Path,default=ENGINE)
    cli.add_argument("--build-only", action="store_true")
    opts = cli.parse_args()
    build()
    if not opts.build_only:
        report = HERE/"report.json"
        before = report.stat().st_mtime_ns if report.exists() else 0
        proc = subprocess.run([str(opts.godot),"--path",str(HERE),"--headless","--audio-driver",
                               "Dummy","--script","res://test.gd"],text=True,encoding="utf8",
                              errors="replace",capture_output=True,timeout=90)
        log = proc.stdout + proc.stderr
        (OUT/"engine.log").write_text(log,encoding="utf8")
        print(log[:1600])
        proc.check_returncode()
        assert "ERROR:" not in log and "leaked at exit" not in log and report.stat().st_mtime_ns>before
        result = json.loads(report.read_text(encoding="utf8"))
        assert result["failed"] == []
