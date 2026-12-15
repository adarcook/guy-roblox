# Guy's Letter World — ממלכת האותיות

Private Guy Playtest • V1 candidate • **Hebrew narration pending**. Track [issue 1](https://github.com/adarcook/guy-roblox/issues/1). [Play with an authorized account](https://www.roblox.com/games/118015300151543).

## Build and verify

Use Rojo 7.7.1 and Lune 0.11.1 on PATH. Create build/ first.

```
rojo build default.project.json -o build/playtest.rbxl
lune run tests/rules.luau
```

Open that output in Studio and press F5. Standalone files keep session progress only. The warning at the bottom indicates unconfirmed cloud storage. Do not enable Studio access to live data for this check.

GitHub Actions builds, verifies the artifact and runs tests on PRs and main. Pushes and manual runs on main publish to the guarded Guy universe and place in scripts/publish.py via ROBLOX_API_KEY. To roll back, revert the affected commits and run the same checks on main. Never commit credentials or place files.

## How to extend

- Append a stable id to src/shared/Levels.luau. Order controls unlocking. Include one Hebrew word starting with its letter, three distinct model keys including the answer, theme, hint, action and count. Keep old ids stable to preserve collections. Home and collection paginate in threes.
- Add the model in client/Art.luau at the local origin facing +Z, about five studs tall. Scene handles camera, projections and islands. Reuse jump (1), release (3) or ride (3) in Actions. Add a new handler only for a new interaction. Server validates distinct touches and ride order.
- Main coordinates UI, Actions and Audio. Add approved voice keys following [VOICE](docs/VOICE.md). Meshes are original procedural geometry. Music sequences the bundled Roblox volume_slider.ogg cue. Feedback uses bundled action_jump.mp3 within Roblox. No external model or audio IDs ship.
- Shared Game owns transitions. Server Session holds a state per Player and uses UserId with UpdateAsync in GuyCollection_v1. Progress merges earned keys monotonically, so a failed read cannot erase existing unlocks. Retry dirty writes every 30 seconds and on exit. No microphone, commerce or custom chat.
- Extend tests/rules.luau and [tablet checks](docs/PLAYTEST.md). Automated restore checks exercise state serialization logic in memory. Verify cloud persistence separately.
