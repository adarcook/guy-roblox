"""Read only catalog data from main. Never check out or execute remote code."""
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import time

from voice_assets import Pending

REMOTE = "https://github.com/adarcook/guy-roblox.git"
CATALOG = "voice.json"
TARGET = "src/client/Voices.luau"


def git(*args, data=None, index=None):
    env = os.environ.copy()
    env.pop("GUY_ASSET_KEY", None)
    if index:
        env["GIT_INDEX_FILE"] = str(index)
    return subprocess.check_output(["git", *args], input=data, env=env, timeout=120).decode().strip()


def commit(base, files):
    # Temporary index preserves the installed bridge and user's working tree.
    with tempfile.TemporaryDirectory() as folder:
        index = Path(folder) / "index"
        git("read-tree", base, index=index)
        for name, source in files.items():
            blob = git("hash-object", "-w", "--stdin", data=source.encode("utf8"))
            git("update-index", "--cacheinfo", f"100644,{blob},{name}", index=index)
        tree = git("write-tree", index=index)
        return git("commit-tree", tree, "-p", base, "-m", "Refresh approved Guy narration")


def watch(generate):
    last = None
    while True:
        base = git("ls-remote", "--exit-code", REMOTE, "refs/heads/main").split()[0]
        if base != last:
            git("fetch", "--no-tags", REMOTE, base)
            try:
                old = git("show", base + ":" + CATALOG)
                catalog, source = generate(old)
                files = {CATALOG: catalog, TARGET: source}
                digest = hashlib.sha256(catalog.encode("utf8")).hexdigest()[:10]
                branch = f"refs/heads/codex/voice-{base[:12]}-{digest}"
                changed = catalog.strip() != old or source.strip() != git("show", base + ":" + TARGET)
                if changed and not git("ls-remote", REMOTE, branch):
                    git("push", REMOTE, commit(base, files) + ":" + branch)
                    print("Ready for review:", branch)
                last = base
            except Pending as pending:
                print("Waiting for Roblox", pending)
        time.sleep(120)
