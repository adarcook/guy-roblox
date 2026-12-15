"""Read only catalog data from main. Never check out or execute remote code."""
import os
from pathlib import Path
import subprocess
import tempfile
import time

from voice_assets import Pending

REMOTE = "https://github.com/adarcook/guy-roblox.git"
TARGET = "src/client/Voices.luau"


def git(*args, data=None, index=None):
    env = os.environ.copy()
    env.pop("GUY_ASSET_KEY", None)
    if index:
        env["GIT_INDEX_FILE"] = str(index)
    return subprocess.check_output(["git", *args], input=data, env=env, timeout=120).decode().strip()


def commit(base, source):
    # Temporary index preserves the installed bridge and user's working tree.
    with tempfile.TemporaryDirectory() as folder:
        index = Path(folder) / "index"
        git("read-tree", base, index=index)
        blob = git("hash-object", "-w", "--stdin", data=source.encode())
        git("update-index", "--cacheinfo", f"100644,{blob},{TARGET}", index=index)
        tree = git("write-tree", index=index)
        return git("commit-tree", tree, "-p", base, "-m", "Refresh approved Guy narration")


def watch(generate):
    last = None
    while True:
        base = git("ls-remote", "--exit-code", REMOTE, "refs/heads/main").split()[0]
        if base != last:
            git("fetch", "--no-tags", REMOTE, base)
            try:
                source = generate(git("show", base + ":voice.json"))
                branch = "refs/heads/codex/voice-" + base[:12]
                if source.strip() != git("show", base + ":" + TARGET) and not git("ls-remote", REMOTE, branch):
                    git("push", REMOTE, commit(base, source) + ":" + branch)
                    print("Ready for review:", branch)
                last = base
            except Pending as pending:
                print("Waiting for Roblox", pending)
        time.sleep(120)
