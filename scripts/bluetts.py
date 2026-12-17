"""Run under Mosaic's Python in UTF-8 mode using only local model files."""
import hashlib
from importlib.metadata import version
import json
import os
from pathlib import Path
import re
import sys


PHONEMES = re.compile(r"[a-z\u0250-\u02ff\u0300-\u036f .,!?\-]{1,300}\Z")


def validate_phonemes(value):
    if not isinstance(value, str) or PHONEMES.fullmatch(value) is None:
        raise ValueError("Explicit phonemes contain unsupported characters")


def write_clip(payload, output):
    phonemes = payload["phonemes"]
    if phonemes is not None:
        validate_phonemes(phonemes)

    from blue_onnx import BlueTTS
    from huggingface_hub import hf_hub_download
    import soundfile

    recipe = payload["synthesis"]
    blue = Path(os.environ["GUY_BLUE_DIR"]).resolve(strict=True)
    repo = "models--" + recipe["model"].replace("/", "--")
    if blue.parts[-3:] != (repo, "snapshots", recipe["revision"]):
        raise ValueError("GUY_BLUE_DIR must be the catalog's local model snapshot")
    style = blue / recipe["style"]
    if hashlib.sha256(style.read_bytes()).hexdigest() != recipe["style_sha256"]:
        raise ValueError("Local voice style differs from the catalog")
    if version("blue-onnx") != recipe["engine_version"]:
        raise ValueError("Installed BlueTTS version differs from the catalog")

    renikud = hf_hub_download("notmax123/RenikudPlus", "model.onnx",
                              revision=recipe["renikud_revision"], local_files_only=True)
    engine = BlueTTS(onnx_dir=str(blue), style_json=str(style), renikud_path=renikud,
                     config_path=str(blue / "tts.json"))
    samples, rate = engine.synthesize(
        payload["text"] if phonemes is None else phonemes,
        lang=recipe["language"], speed=recipe["speed"],
        text_is_phonemes=phonemes is not None, normalize_text=recipe["normalize_text"],
        total_step=recipe["steps"], cfg_scale=recipe["cfg_scale"], silence_duration=recipe["silence_duration"],
        pace_blend=recipe["pace_blend"], pace_dpt_ref=recipe["pace_dpt_ref"], peak_limit=recipe["peak_limit"],
    )
    soundfile.write(output, samples, rate, subtype=recipe["subtype"])


if __name__ == "__main__":
    write_clip(json.loads(sys.stdin.buffer.read().decode("utf8")), sys.argv[1])
