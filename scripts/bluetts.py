"""Run with Mosaic's Python environment. No download or microphone required."""
import os
from pathlib import Path
import sys


def write_clip(text, output):
    from blue_onnx import BlueTTS
    from huggingface_hub import hf_hub_download
    import soundfile

    blue = Path(os.environ["GUY_BLUE_DIR"]).resolve(strict=True)
    style = blue / "voices/libri_male_6209.json"
    renikud = hf_hub_download("notmax123/RenikudPlus", "model.onnx",
                              revision="679c56ca449d41873fb8ff7711ddf7563d28198f",
                              local_files_only=True)
    engine = BlueTTS(onnx_dir=str(blue), style_json=str(style), renikud_path=renikud)
    samples, rate = engine.synthesize(text, lang="he")
    soundfile.write(output, samples, rate, subtype="PCM_16")


if __name__ == "__main__":
    write_clip(sys.stdin.buffer.read().decode(), sys.argv[1])
