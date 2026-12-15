# Guy Roblox

Independent Roblox project for Guy. Infrastructure adapted from `adarcook/ido-roblox`; no Ido game assets or scripts are included.

## Workflow
GitHub → Rojo build → GitHub Actions checks → (later, explicitly enabled) Roblox Playtest → Guy's tablet.

## Safety
Publishing is disabled until a separate Guy Experience, Universe ID, Place ID and Open Cloud API key are configured. Never reuse Ido's credentials or identifiers.

## Local build
Use Rojo 7.7.1: `rojo build default.project.json -o build/playtest.rbxl` (create `build/` first). This produces a minimal empty place, not a playable game.

## Next
Create a separate private Guy Roblox Experience, collect Universe and Place IDs, then configure GitHub variables/secrets and test publishing only after explicit approval. Game design is pending discussion with Guy.
