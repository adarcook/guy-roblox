"""Local, data-only narration bridge. No engine or network access on import."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import wave


def catalog(raw):
    def unique(pairs):
        result = dict(pairs)
        if len(result) != len(pairs):
            raise ValueError("Duplicate narration key")
        return result

    lines = json.loads(raw, object_pairs_hook=unique)
    if not isinstance(lines, dict) or not 1 <= len(lines) <= 100:
        raise ValueError("Invalid catalog")
    for key, text in lines.items():
        if not re.fullmatch("[a-z][a-z0-9_]{0,63}", key):
            raise ValueError(key)
        if not isinstance(text, str) or not re.fullmatch(r"[\u0591-\u05f4 !?.,…־–׳״-]{1,300}", text) or not re.search("[א-ת]", text):
            raise ValueError(key)
    return lines


def synthesize(text, path):
    adapter = Path(__file__).with_name("bluetts.py")
    subprocess.run([sys.executable, adapter, path], input=text.encode(), check=True, timeout=180,
                   env={k: v for k, v in os.environ.items() if k != "GUY_ASSET_KEY"})


def validate(path):
    if path.stat().st_size > 20_000_000:
        raise ValueError("Oversized WAV")
    with wave.open(str(path)) as audio:
        frames = audio.getnframes()
        size = frames * audio.getsampwidth() * audio.getnchannels()
        if not 0 < frames <= 420 * audio.getframerate() or len(audio.readframes(frames)) != size:
            raise ValueError("Invalid WAV length")


def render(lines, cache, engine=synthesize, upload=None):
    cache.mkdir(parents=True, exist_ok=True)
    ids = {}
    for key, text in lines.items():
        digest = hashlib.sha256(text.encode()).hexdigest()
        path = cache / (digest + ".wav")
        if not path.exists():
            with tempfile.TemporaryDirectory(dir=cache) as work:
                temp = Path(work) / "clip.wav"
                engine(text, temp)
                validate(temp)
                temp.replace(path)
        validate(path)
        print(key, path)
        if upload:
            asset = str(upload(key, path))
            if not re.fullmatch("[1-9][0-9]*", asset):
                raise ValueError("Invalid audio ID")
            ids[key] = asset
    return ids


def mapping(ids):
    rows = [f'    ["{key}"] = "{ids[key]}",' for key in sorted(ids)]
    return "\n".join(["return {", *rows, "}", ""])


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--level")
    parser.add_argument("--upload", action="store_true")
    parser.add_argument("--watch", action="store_true")
    args = parser.parse_args()
    cache = Path(os.environ["LOCALAPPDATA"]) / "GuyVoice"
    upload = None
    if args.upload:
        from voice_assets import uploader
        upload = uploader()
    if args.watch:
        if args.level or not upload:
            parser.error("--watch requires --upload and the full catalog")
        from voice_watch import watch
        watch(lambda raw: mapping(render(catalog(raw), cache, upload=upload)))
    else:
        lines = catalog(Path("voice.json").read_bytes())
        if args.level:
            lines = {k: v for k, v in lines.items() if k.rpartition("_")[0] == args.level}
            if not lines:
                parser.error("Unknown level")
        ids = render(lines, cache, upload=upload)
        if ids:
            (cache / "Voices.luau").write_text(mapping(ids), encoding="utf8")
