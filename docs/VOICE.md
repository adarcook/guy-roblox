# Hebrew narration

The pinned BlueTTS 2.5 ONNX bundle uses speaker style `libri_male_6209`, derived from the LibriTTS-R train-clean-100 corpus (reader 6209, deckerteach). LibriTTS-R is licensed under CC BY 4.0: https://www.openslr.org/141/ and https://creativecommons.org/licenses/by/4.0/. The recordings here are synthesized outputs, not the original corpus recordings. BlueTTS's code and component weights have distinct licenses; see https://bluetts.com/open-source-text-to-speech and the bundle's LICENSES.md for the applicable conditions and restrictions.

[voice.json](../voice.json) contains the synthesis settings and clip records. Each clip has a stable ID and Hebrew text. Words with a reviewed recording also have explicit phonemes and an approval containing the source filename, the SHA-256 of the exact WAV, and the SHA-256 of its synthesis settings. New World 1 narration uses per-clip speed and active-sample RMS targets, included in each clip's cache and approval identity, so existing approvals keep their original global recipe. The reviewed Bet file is `bet_1.wav`. All 27 World 1 sentences have listening approval and uploaded asset IDs; Creator Dashboard confirmed playback grants to universe `10788254967`. The local Studio Play run confirmed `IsPlaying` for 21 of 27 clips without load or playback timeouts. Audible confirmation, music ducking with a music source present, cloud persistence and physical tablet testing remain outstanding.

The cache key includes text, phonemes, the model repository and revision, the style hash, the adapter package version and the synthesis settings. The renderer imports a matching approved WAV from `GuyVoice\pronunciation-test` and reuses it on later runs. Regenerated audio is pending unless it matches the approved content hash. The WAV checks cover mono PCM16, the configured rate, duration, truncation and signal levels. Pronunciation approval comes from listening.

## Run locally in PowerShell

From the repository root, use the existing Mosaic environment and model snapshot.

```powershell
$py = 'C:\Users\orele\git-workspaces\mosaic-core\.venv\Scripts\python.exe'
$env:GUY_BLUE_DIR = 'C:\Users\orele\.cache\huggingface\hub\models--notmax123--BlueTTS2.5-onnx\snapshots\468da64b4a51795a7594a3637727dbaf876b6df2'
& $py -c "import blue_onnx, soundfile, huggingface_hub; print('Dependencies OK')"
& $py scripts/voice.py --id bet --id lion --id balloon --id camel
& $py scripts/voice.py --level lion
$env:GUY_REAL_VOICE = '1'
& $py -m unittest discover -s tests -v
Remove-Item Env:GUY_REAL_VOICE
```

Use `--id` once per selected clip or omit filters to render the catalog. The wrapper starts the adapter with Python UTF-8 mode and sends UTF-8 JSON over stdin. It uses the local model and Renikud cache. Each rendered file is printed with its approval status. To approve a newly reviewed file, give it a stable filename under `pronunciation-test`, record the file SHA-256 and its cache filename stem (the recipe SHA-256) in the clip's approval, then review that catalog change. Remove or replace stale approval and asset metadata when revising a clip. Keep audio and credentials outside Git.

## Roblox audio pilot

Verify in Creator Dashboard that Guy Playtest, universe `10788254967`, uses the intended user or group creator. Roblox's place lookup confirmed that place `118015300151543` belongs to this universe. The upload adapter checks that link again and checks the creator when the public API exposes it. The private game's unauthenticated response hid the creator, so set GUY_OWNER only after confirming the creator in the Dashboard. Use the Dashboard to verify the creator ID, key scope, usage rights, remaining upload quota and the ability to grant experience access before submitting any audio.

The pinned [BlueTTS bundle](https://huggingface.co/notmax123/BlueTTS2.5-onnx) attributes voice 6209 to LibriTTS-R. Record the applicable terms and attribution for the pinned model and voice before uploading. Check the current private audio requirements, import quota and experience permission controls in [Audio assets](https://create.roblox.com/docs/audio/assets) and the [Assets API guide](https://create.roblox.com/docs/cloud/guides/usage-assets).

After verification, use an Assets Read/Write key for the verified creator in a local PowerShell process. Start with the three first-world words.

```powershell
$env:GUY_OWNER = Read-Host 'Verified Guy Playtest creator (userId:NUMBER or groupId:NUMBER)'
$env:GUY_ASSET_KEY = [Net.NetworkCredential]::new('', (Read-Host 'Assets key' -AsSecureString)).Password
& $py scripts/voice.py --id lion --id balloon --id camel --upload
Remove-Item Env:GUY_ASSET_KEY -ErrorAction SilentlyContinue
```

A pending operation can be polled by rerunning the same command. The receipt keys on WAV SHA-256 and creator, so aliases reuse the same upload. A timeout or ambiguous POST leaves a reservation. Reconcile the named receipt with Creator Dashboard before deciding whether to clear it. A rejected result requires review. Keep the assets private and check moderation and the Guy Playtest usage grant for each ID.

The command stages the full catalog in `%LOCALAPPDATA%\GuyVoice\voice.staged.json` and a complete Luau projection alongside it. After verifying the asset-to-word mapping and experience grants, review the additions to `voice.json`, regenerate the projection with `& $py scripts/voice.py --sync-map`, and use the existing draft PR workflow. Studio and the tablet consume only Roblox asset IDs and can play without this desktop after publication. An empty mapping leaves Hebrew text and game effects available.

## Catalog watch

For later use with approved clips on protected `main`, run `& $py scripts/voice.py --id lion --id balloon --id camel --watch --upload` with the verified environment above. Run a single watcher and stop with Ctrl+C. It reads the JSON from GitHub every two minutes without checking out code. It proposes only the catalog and generated Luau map on a review branch. Review the branch and verify experience grants before merge. The existing publication workflow runs on main, so merge and publishing require separate authorization.

Local integration verified all 15 original WAV hashes and signal checks and synthesized Bet and the lion instruction through the installed BlueTTS process. The new outputs have no listening approval. Roblox upload and audio playback are pending verified creator access and an Assets key.
