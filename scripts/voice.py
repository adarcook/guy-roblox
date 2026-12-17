"""Validate, render and stage playback IDs from the Guy narration catalog."""
import argparse
from array import array
from copy import deepcopy
import hashlib
import json
import math
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import wave


ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "voice.json"
VOICES = ROOT / "src/client/Voices.luau"
CHAPTERS = ROOT / "src/client/NarrationChapters.luau"
KEY = r"[a-z][a-z0-9_]{0,63}"
SHA = r"[a-f0-9]{64}"
ASSET = r"[1-9][0-9]*"
RECIPE_FIELDS = {
    "model", "revision", "style", "style_sha256", "engine_version", "renikud_revision",
    "language", "speed", "normalize_text", "steps", "cfg_scale", "silence_duration",
    "pace_blend", "pace_dpt_ref", "peak_limit", "sample_rate", "subtype",
}
CLIP_FIELDS = {"text", "phonemes", "speed", "loudness_target_dbfs", "approval"}


def unique(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError("Duplicate catalog key")
    return result


def match(pattern, value):
    return isinstance(value, str) and re.fullmatch(pattern, value) is not None


def number(value, lower, upper):
    return type(value) in (int, float) and lower <= value <= upper


def catalog(raw):
    data = json.loads(raw, object_pairs_hook=unique)
    if not isinstance(data, dict) or data.keys() != {"synthesis", "chapters", "clips"}:
        raise ValueError("Expected synthesis, chapters and clips")
    recipe, clips = data["synthesis"], data["clips"]
    chapters = data["chapters"]
    if not isinstance(recipe, dict) or recipe.keys() != RECIPE_FIELDS:
        raise ValueError("Invalid synthesis settings")
    if not (
        match(r"[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+", recipe["model"])
        and match(r"[a-f0-9]{40}", recipe["revision"])
        and match(r"voices/[a-zA-Z0-9_-]+\.json", recipe["style"])
        and match(SHA, recipe["style_sha256"])
        and match(r"\d+\.\d+\.\d+", recipe["engine_version"])
        and match(r"[a-f0-9]{40}", recipe["renikud_revision"])
        and recipe["language"] == "he"
        and number(recipe["speed"], 0.25, 3)
        and type(recipe["normalize_text"]) is bool
        and type(recipe["steps"]) is int and number(recipe["steps"], 1, 50)
        and number(recipe["cfg_scale"], 0, 20)
        and number(recipe["silence_duration"], 0, 5)
        and (recipe["pace_blend"] is None or number(recipe["pace_blend"], 0, 1))
        and (recipe["pace_dpt_ref"] is None or number(recipe["pace_dpt_ref"], 0.01, 20))
        and number(recipe["peak_limit"], 0.01, 1)
        and recipe["sample_rate"] in (16000, 22050, 24000, 44100, 48000)
        and recipe["subtype"] == "PCM_16"
    ):
        raise ValueError("Invalid synthesis value")
    if not isinstance(clips, dict) or not 1 <= len(clips) <= 100:
        raise ValueError("Invalid clips")
    expected_chapters = {"forest", "sky_islands", "treasure_desert", "final_castle"}
    if not isinstance(chapters, dict) or set(chapters) != expected_chapters:
        raise ValueError("Invalid World 1 chapters")
    for chapter, events in chapters.items():
        if not isinstance(events, dict) or not events:
            raise ValueError(f"Invalid chapter events: {chapter}")
        for event, clip_id in events.items():
            if not match(KEY, event) or not isinstance(clip_id, str) or clip_id not in clips:
                raise ValueError(f"Invalid narration reference: {chapter}.{event}")
    asset_hashes = {}
    for key, clip in clips.items():
        if not match(KEY, key) or not isinstance(clip, dict) or clip.keys() - CLIP_FIELDS:
            raise ValueError(f"Invalid clip: {key!r}")
        text = clip.get("text")
        if not match(r"[\u0591-\u05f4 !?.,…־–׳״-]{1,300}", text) or not re.search("[א-ת]", text):
            raise ValueError(f"Invalid Hebrew: {key}")
        if "phonemes" in clip and not match(r"[a-z\u0250-\u02ff\u0300-\u036f .,!?\-]{1,300}", clip["phonemes"]):
            raise ValueError(f"Invalid phonemes: {key}")
        if "speed" in clip and not number(clip["speed"], 0.25, 3):
            raise ValueError(f"Invalid clip speed: {key}")
        if "loudness_target_dbfs" in clip and not number(clip["loudness_target_dbfs"], -36, -16):
            raise ValueError(f"Invalid loudness target: {key}")
        if "approval" not in clip:
            continue
        approval = clip["approval"]
        if (not isinstance(approval, dict)
                or approval.keys() - {"file", "wav_sha256", "recipe_sha256", "asset_id"}
                or not match(r"[a-z][a-z0-9_]{0,63}\.wav", approval.get("file"))
                or not match(SHA, approval.get("wav_sha256"))
                or not match(SHA, approval.get("recipe_sha256"))):
            raise ValueError(f"Invalid approval: {key}")
        if "asset_id" in approval:
            asset, digest = approval["asset_id"], approval["wav_sha256"]
            if not match(ASSET, asset) or asset_hashes.setdefault(asset, digest) != digest:
                raise ValueError(f"Invalid Roblox audio mapping: {key}")
    return data


def settings(recipe, clip):
    clip_recipe = {**recipe, "speed": clip["speed"]} if "speed" in clip else recipe
    result = {"synthesis": clip_recipe, "text": clip["text"], "phonemes": clip.get("phonemes")}
    if "loudness_target_dbfs" in clip:
        result["loudness_target_dbfs"] = clip["loudness_target_dbfs"]
    return result


def recipe_hash(recipe, clip):
    raw = json.dumps(settings(recipe, clip), ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    return hashlib.sha256(raw.encode("utf8")).hexdigest()


def file_hash(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def current_approval(recipe, clip):
    approval = clip.get("approval")
    if approval and approval["recipe_sha256"] == recipe_hash(recipe, clip):
        return approval
    return None


def synthesize(recipe, clip, path):
    adapter = Path(__file__).with_name("bluetts.py")
    env = {k: v for k, v in os.environ.items() if k.upper() not in {"GUY_ASSET_KEY", "ROBLOX_API_KEY"}}
    payload = json.dumps(settings(recipe, clip), ensure_ascii=False).encode("utf8")
    subprocess.run([sys.executable, "-X", "utf8", adapter, path], input=payload,
                   check=True, timeout=180, env=env)


def validate(path, recipe):
    if path.stat().st_size > 20_000_000:
        raise ValueError("Oversized WAV")
    with wave.open(str(path)) as audio:
        rate, frames = audio.getframerate(), audio.getnframes()
        if (audio.getnchannels() != 1 or audio.getsampwidth() != 2
                or rate != recipe["sample_rate"] or not 0.15 * rate <= frames <= 30 * rate):
            raise ValueError("Expected mono PCM16 WAV at the catalog rate, 0.15–30 seconds")
        samples = array("h")
        samples.frombytes(audio.readframes(frames))
    if sys.byteorder != "little":
        samples.byteswap()
    if len(samples) != frames:
        raise ValueError("Truncated WAV")
    peak = max(abs(sample) for sample in samples)
    centered_power = sum(sample * sample for sample in samples) / frames - (sum(samples) / frames) ** 2
    if not 200 <= peak < 32767 or centered_power < 70 ** 2:
        raise ValueError("WAV is silent, too quiet, or clipped")


def normalize_loudness(path, target_dbfs):
    with wave.open(str(path), "rb") as audio:
        params = audio.getparams()
        if params.nchannels != 1 or params.sampwidth != 2 or params.comptype != "NONE":
            raise ValueError("Loudness normalization requires mono PCM16 WAV")
        samples = array("h")
        samples.frombytes(audio.readframes(params.nframes))
    if sys.byteorder != "little":
        samples.byteswap()
    if not samples:
        raise ValueError("Cannot normalize an empty WAV")
    peak = max(abs(sample) for sample in samples)
    threshold = max(100, int(peak * 0.02))
    active = [sample for sample in samples if abs(sample) >= threshold]
    if not active or peak == 0:
        raise ValueError("Cannot normalize a silent WAV")
    rms = math.sqrt(sum(sample * sample for sample in active) / len(active))
    target = 32767 * 10 ** (target_dbfs / 20)
    ceiling = 32767 * 10 ** (-1 / 20)
    gain = min(target / rms, ceiling / peak)
    normalized = array("h", (round(sample * gain) for sample in samples))
    if sys.byteorder != "little":
        normalized.byteswap()
    with wave.open(str(path), "wb") as audio:
        audio.setparams(params)
        audio.writeframes(normalized.tobytes())


def render(data, cache, keys=None, engine=synthesize, upload=None):
    recipe = data["synthesis"]
    clips = data["clips"]
    keys = list(clips if keys is None else keys)
    if upload:
        # Preflight every selected recording before making any POST.
        uploads = [(key, current_approval(recipe, clips[key])) for key in keys]
        for key, approval in uploads:
            if not approval:
                raise ValueError(f"Upload blocked for {key}: no current recording approval")
    cache.mkdir(parents=True, exist_ok=True)
    staged = deepcopy(data)
    paths = {}
    for key in keys:
        clip = clips[key]
        clip_recipe = settings(recipe, clip)["synthesis"]
        approval = current_approval(recipe, clip)
        digest = recipe_hash(recipe, clip)
        path = cache / (digest + ".wav")
        approved = approval and path.is_file() and file_hash(path) == approval["wav_sha256"]
        original = cache / "pronunciation-test" / approval["file"] if approval else None
        if not approved and original and original.is_file():
            validate(original, clip_recipe)
            if file_hash(original) != approval["wav_sha256"]:
                raise ValueError(f"Approved recording hash mismatch: {key}")
            with tempfile.TemporaryDirectory(dir=cache) as work:
                temp = Path(work) / "clip.wav"
                shutil.copyfile(original, temp)
                temp.replace(path)
        elif not path.exists():
            with tempfile.TemporaryDirectory(dir=cache) as work:
                temp = Path(work) / "clip.wav"
                engine(recipe, clip, temp)
                validate(temp, clip_recipe)
                if "loudness_target_dbfs" in clip:
                    normalize_loudness(temp, clip["loudness_target_dbfs"])
                validate(temp, clip_recipe)
                temp.replace(path)
        validate(path, clip_recipe)
        approved = approval and file_hash(path) == approval["wav_sha256"]
        print(key, "approved" if approved else "pending approval", path)
        if upload and not approved:
            raise ValueError(f"Upload blocked for {key}: WAV SHA-256 differs from approval")
        paths[key] = path
    if upload:
        for key, approval in uploads:
            if "asset_id" in approval:
                continue
            asset = str(upload(key, paths[key], approval["wav_sha256"]))
            if not match(ASSET, asset):
                raise ValueError(f"Invalid Roblox audio ID: {key}")
            staged["clips"][key]["approval"]["asset_id"] = asset
    return staged


def mapping(data):
    rows = []
    for key, clip in sorted(data["clips"].items()):
        approval = current_approval(data["synthesis"], clip)
        if approval and "asset_id" in approval:
            asset = approval["asset_id"]
            rows.append(f'    ["{key}"] = "{asset}",')
    return "\n".join([
        "-- Generated from voice.json by scripts/voice.py --sync-map.",
        "return {", *rows, "}", "",
    ])


def chapter_mapping(data):
    lines = ["-- Generated from voice.json by scripts/voice.py --sync-map.", "return {"]
    for chapter, events in data["chapters"].items():
        lines.append(f'    ["{chapter}"] = {{')
        for event, clip in events.items():
            lines.append(f'        ["{event}"] = "{clip}",')
        lines.append("    },")
    lines.extend(["}", ""])
    return "\n".join(lines)


def serialize(data):
    return json.dumps(data, ensure_ascii=False, indent=2) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--id", action="append", help="Select a clip. Repeat for several clips.")
    parser.add_argument("--level", help="Select the four legacy adventure cues.")
    parser.add_argument("--chapter", help="Select every narration clip referenced by a World 1 chapter.")
    parser.add_argument("--upload", action="store_true")
    parser.add_argument("--watch", action="store_true")
    parser.add_argument("--sync-map", action="store_true", help="Write the runtime map from the catalog only.")
    args = parser.parse_args()
    data = catalog(CATALOG.read_bytes())
    if args.sync_map:
        if args.id or args.level or args.chapter or args.upload or args.watch:
            parser.error("--sync-map must be used on its own")
        VOICES.write_text(mapping(data), encoding="utf8")
        CHAPTERS.write_text(chapter_mapping(data), encoding="utf8")
        return
    if sum(bool(value) for value in (args.id, args.level, args.chapter)) > 1:
        parser.error("Choose --id, --level or --chapter")
    keys = list(dict.fromkeys(args.id or []))
    if args.level:
        keys = [key for key in data["clips"] if key.rpartition("_")[0] == args.level]
        if not keys:
            parser.error("Unknown level")
    if args.chapter:
        if args.chapter not in data["chapters"]:
            parser.error("Unknown chapter")
        keys = list(dict.fromkeys(data["chapters"][args.chapter].values()))
    if any(key not in data["clips"] for key in keys):
        parser.error("Unknown narration ID")
    if args.upload and not keys:
        parser.error("--upload requires an explicit --id selection")
    if args.watch and (not args.upload or not args.id):
        parser.error("--watch requires --upload with an explicit --id selection")
    cache = Path(os.environ["LOCALAPPDATA"]) / "GuyVoice"
    upload = None
    if args.upload:
        from voice_assets import uploader
        upload = uploader()
    if args.watch:
        from voice_watch import watch

        def generate(raw):
            remote = catalog(raw)
            staged = render(remote, cache, keys, upload=upload)
            return serialize(staged), mapping(staged)

        watch(generate)
    else:
        staged = render(data, cache, keys or None, upload=upload)
        if upload:
            (cache / "voice.staged.json").write_text(serialize(staged), encoding="utf8")
            (cache / "Voices.luau").write_text(mapping(staged), encoding="utf8")
            (cache / "NarrationChapters.luau").write_text(chapter_mapping(staged), encoding="utf8")


if __name__ == "__main__":
    from voice_assets import Pending
    try:
        main()
    except Pending as pending:
        sys.exit(f"Waiting for Roblox: {pending}. Resume with the same selection.")
