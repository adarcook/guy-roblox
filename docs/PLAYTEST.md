# Guy Playtest

## World 1 adventure candidate

The village uses four custom R15 descriptions assembled from Roblox catalog items. Each has classic jeans and one layered jacket. Headphones, an explorer cap, an animal hood, distinct hair, and faces make the four characters recognizable. The patrols and locomotion are shared. Omer helps fight the forest cloud, and Noa and Eitan run to the plaza during the star shower. Studio constructed all four clothed R15 models in memory and returned the expected jackets, accessories, and pants. Their assembled appearance, motion, and accessory fit still need visual verification. [Roblox character appearance](https://create.roblox.com/docs/characters/appearance)

The optional forest boss announces its arrival near the forest, shares a health display, and animates strikes from nearby trained lions. Eligible players keep their own single eight-star award. The star shower starts in the plaza after 45 seconds, lasts 22 seconds, and returns 95 seconds after it ends. Each of its four stars awards two stars once per save. One player collecting a star leaves it available to the others. Practice at a learned letter pad can be repeated immediately. The egg reveals the existing hero and practice stars. Bonus stars still follow the existing repeat-star cooldown. Castle collision and visual state now follow each player's saved completion.

Rojo, Lune, and the Python suite passed. Lune compiled 18 gameplay scripts and checked 46 adventure transitions, learning and retries, concurrent boss strikes, personal reward deduplication, merge and restore, hero upgrades, and castle requirements. Python ran 22 tests with one skipped because the local Mosaic voice integration is opt-in. The existing Studio smoke build now also compiles both test drivers. The isolated candidate is `build/playtest.rbxl`, and the instrumented copy is `build/studio-smoke.rbxl`.

The version 41 runtime log and the candidate runs use the same production Studio build `0.751.0.7511598`, with Direct3D 11 on the Dell Vostro 15 3510 laptop's integrated Intel Iris Xe. The earlier blocker came from treating the separate desktop GPU restriction as a requirement for headless Studio. The local Voxel lighting migration notice did not prevent rendering or gameplay checks.

Studio's solo smoke returned `PASS` through castle completion. It checked the adventure gate, all four dressed villagers, the guardian and letter gates, wrong-answer retries, the practice egg, the forest boss, personal shower stars and cleanup, a lion upgrade, balloon flight and camel riding, and the finale. The four desert narration checks verified playback advancement. The iPad Air 5th Generation simulator showed touch controls in both orientations. A landscape tap on an incorrect choice retained zero stars and a retry prompt. A tap on the lion awarded eight stars, and portrait practice showed all three choices. Local screenshots are in `build/studio-solo-castle.jpg`, `build/studio-ipad-landscape-villager.jpg`, and `build/studio-ipad-portrait-practice.jpg`. Physical tablet play and audible narration still require separate checks.

For both builds, the laptop sampled 180 rendered frames after 90 warm-up frames from the same plaza camera, at emulated 1180×820 landscape and Studio quality level 10, with no active shower. Median and p95 were 17.2 ms and 21.2 ms on version 41, and 16.9 ms and 21.0 ms on the candidate. These are simulator timings from the laptop. [Studio test modes](https://create.roblox.com/docs/studio/testing-modes)

The version 41 Rojo artifact also produced two independent save records with learned letters, purchased hero levels, stars, and the forest reward. The candidate restored their balances, ownership, and upgrade levels, then merged one shower reward twice for one record. Only that record gained stars and only once. This exercised the packaged restore and merge code with local records. Runtime cloud saves are separate.

The Studio server-and-clients smoke returned `PASS` with two connected clients. Player 2's question and zero-star balance persisted while Player 1 learned Aleph. After both learned it, a third client joined and disconnected during the cloud battle with no reward. Both remaining players earned exactly eight stars. The same shower star paid both independently and paid Player 1 only once. Player 1's lion upgrade and castle completion left Player 2's lion level, guardian flag, and gate collision separate. The driver uses a 95-second window only in the local membership test to account for Studio launching a third process. Normal solo gameplay used the production 35-second setting. The local evidence is in `build/studio-multiplayer-evidence.log`.

Studio published version 48 to Place `118015300151543` in the existing private experience from commit `8ccf17c5f397361cf86ac59b42be66e5a99ef8a2`. The tested Rojo artifact SHA-256 was `44aa257b07d70436f6d2c2269edfa1c4d15b91ad96d7d22e9aaddafadf41d659`. Roblox's published history confirmed version 48 as active, and Studio reopened it with all 18 gameplay script fingerprints matching the tested artifact. A fresh Studio playtest from the reopened place loaded four villagers, accepted a wrong answer followed by a correct answer for eight stars, and awarded the forest reward for a sixteen-star balance while the original guardian gate stayed locked. The experience remained private. The release check used Studio, so live DataStore writes were outside this run. [Published place version history](https://create.roblox.com/dashboard/creations/experiences/10788254967/places/118015300151543/version-history)

The previous published release was version 41, tied to commit `24fd8bbc2e4e765a27630486788da21a1df9c678`. It is preserved as `build/release-v41-24fd8bb.rbxl` with SHA-256 `2e621bf8e874aaaf73583750e0d43c6d5e409beb912aa698812755cb3b8e0992`.

If a future verified publication must be rolled back before anyone earns shower stars, republish the preserved version 41 artifact to the same private place. Once a shower reward may exist in a player save, build a corrective release from the preserved gameplay baseline with the four shower reward IDs and values retained in `Config.starRewards`. Verify restore, merge, balances, and purchased hero levels before publishing that corrective release. Keep the existing DataStore and keys so players retain stars and upgrades earned after version 41. [Roblox rollback instructions](https://create.roblox.com/docs/projects/version-history)

## World 1 village and forest encounter — 20 December 2026

The running-island HUD is the starting interface. `LetterWorld` opens through the purple adventure gate and closes when returning to the island. The Studio smoke test checks both interfaces through a round trip and then continues through the World 1 route.

Four named game characters patrol short routes, greet nearby players and celebrate at practice-star stops. Their practice stars have no effect on player balances. Omer can start an optional fight with the forest cloud. Bring the selected lion after learning Aleph to join in. The NPC can land two hits, and nearby players who land a hit and stay until victory each earn eight stars once. The original guardian still unlocks Bet.

Local verification covered 20 Studio smoke phases through castle completion. On the iPad Air 5th Generation simulator in landscape, a wrong answer stayed retryable, the correct answer earned eight stars, and the cloud and guardian awards brought the balance to 26. Buying the lion upgrade moved it to level two and left six stars. A short PC render sample with and without the villagers visible measured a median near 19 ms in each case. Physical tablet frame pacing, touch feel and audible Hebrew narration remain open. The Studio audio checks verified playback progress for the desert introduction, objective, letter and camel question.

The Creator Dashboard listed version 37 as the live release before this change. Its 16 gameplay scripts matched `0aa0b10`. For rollback, open version 37 as a local copy from Studio's Version History and republish it to the same private place if no player has earned the forest reward. If the reward has been earned, ship a corrective build that disables the encounter while retaining `forest_team_victory` in the reward configuration. Version 37 cannot preserve that reward when saving player progress. [Place version history](https://create.roblox.com/dashboard/creations/experiences/10788254967/places/118015300151543/version-history) · [Roblox rollback instructions](https://create.roblox.com/docs/projects/version-history)

Studio published the verified build from `24fd8bbc2e4e765a27630486788da21a1df9c678` to private Guy Playtest as version 41. Creator Dashboard confirmed version 41 under published versions, and all 18 script fingerprints matched the local Rojo artifact after publication. The local build SHA-256 was `2e621bf8e874aaaf73583750e0d43c6d5e409beb912aa698812755cb3b8e0992`.

## World 1 — The Three Lost Heroes, v0.1 candidate — 16 December 2026

Work continues on the existing local branch `codex/hero-evolution-stars` after checkpoint `99b8e7e`. This is a local review candidate, not ready for Guy's acceptance playtest. No place was published during this work and nothing was merged to `main`.

The yellow collectible outlines came from a small star glyph and its stroke rasterizing into rectangles at the old billboard size. The shared star visual now uses larger glyph billboards and lights; collection hides and unparents the client visual while preserving the existing coin IDs and rewards. In the fresh Studio session, Aleph recognition awarded 8 stars, collecting coin 1 raised the balance by 2 and removed its visual, and collecting coins 1–6 brought the balance to 20. The large upgrade button was immediately highlighted; tapping it deducted 20 stars and advanced the authoritative lion to level 2. The level preview and selected companion rendered in the actual Studio window.

Studio gameplay also confirmed the level 2 lion defeated the guardian, and the Bet challenge then rescued the balloon. The touch ability control is visible and a touch activation produced upward movement; one 0.15-second sample measured 23.6 studs/s after the initial 62 studs/s launch had begun to decay. Existing voice assets logged `Sound.IsPlaying=true` for welcome, letter, rescue and reward clips. This is a playback-state check, not proof of audible output. The screenshot endpoint intermittently returned a black 3D viewport; screenshots saved here were captured from the actual Studio window and show the live world.

The shared purchase flow now covers lion, balloon and camel evolution. Simulator tests verify star affordability, exact deductions, maximum levels, save/restore and merge for all three heroes. Full camel, treasure, castle and respawn gameplay were not completed in this fresh session. No end-to-end duration was measured; cloud DataStore persistence and the physical tablet remain unverified.

The official Hebrew story is centralized in `voice.json`, organized by the forest, sky islands, treasure desert and final castle. New chapter recordings were synthesized offline and are pending listening approval outside Git at `%LOCALAPPDATA%\GuyVoice`; the chapter IDs and Hebrew scripts are preserved in `src/client/NarrationChapters.luau` and `voice.json`. They do not yet have approved Roblox audio asset IDs. The local uploader exits with `Set GUY_OWNER from the verified Guy Playtest Creator Dashboard and GUY_ASSET_KEY`; neither variable is configured. Pronunciation listening, asset moderation/access grant, audible playback, event timing, volume ducking and replay verification remain open. Essential narration is therefore a release gate, not a polish item.

The Computer Use audio capture is unavailable in this session because the active model does not support audio input. Studio playback logs do not replace listening verification. The candidate is not ready for Guy's playtest until the narrated chapter clips are reviewed, uploaded and granted to the private experience, then replay and audio playback are verified in Studio.

Automated verification on this candidate: Rojo built the place and Lune compiled 16 packaged scripts and passed the simulator/adventure rules (including 46 adventure transitions and the focused three-hero purchase cases). Python ran 17 tests successfully with 1 skipped. The iPad Air 5th Generation Studio simulator was restored to 1180×820, LandscapeLeft and graphics Level21; its live start screen is saved as [`world1-ipad-start-studio.jpg`](../screenshots/world1-ipad-start-studio.jpg). Physical tablet acceptance and actual full-world playthrough are still outstanding.

Gameplay screenshots from the live Studio window are in [`screenshots/`](../screenshots/): [iPad start](../screenshots/world1-ipad-start-studio.jpg), [lion recognition on iPad](../screenshots/world1-lion-challenge-ipad.jpg), [affordable lion upgrade](../screenshots/world1-lion-upgrade-ready-studio.jpg), [evolved lion](../screenshots/world1-lion-evolved-studio.jpg), [guardian victory](../screenshots/world1-guardian-victory-studio.jpg), [balloon recognition on iPad](../screenshots/world1-balloon-recognition-ipad.jpg), and [rescued balloon on iPad](../screenshots/world1-balloon-rescued-ipad.jpg), along with the desktop Studio captures. The playtest duration is not measured.

## Recognition display investigation, 16 December 2026

Creator Dashboard lists version 9 as the latest published place. A copy opened from Roblox Studio contained the older recognition camera calculation (`max(size) * 1.7`), not the later local `frameChoice` implementation. The downloaded copy is an inspection artifact, not a new source of truth.

The candidate enlarges the recognition panel and frames visible parts individually with a shared camera. In a local Studio run using the iPad Air 5th Generation landscape simulator, the lion, camel and balloon appeared together without obvious clipping. This was an on-screen inspection, not a pixel measurement; the 80% acceptance criterion and a saved screenshot remain outstanding.

On 16 December at 12:02 Israel time, Studio published the local playtest build as version 11 to the existing private place. Creator Dashboard marks version 11 as published. A subsequently downloaded Studio copy's SimulatorView source matched the local source after line-ending normalization. Guy's physical tablet and a fresh server session remain to be checked.

Rojo built successfully, Lune compiled 15 scripts and passed adventure and simulator regression checks, and Python's 16 tests passed with one skipped. The visual test used a local-only driver to move the avatar to the lion landmark; it is excluded from the production build.

## Local narration test, 16 December 2026

Fifteen reviewed recordings were uploaded, approved by Roblox moderation, mapped in `voice.json`, and granted to the existing private experience. A local Studio smoke run passed the six gameplay phases, including wrong and correct recognition answers, and logged `IsPlaying=true` for the welcome and lion introduction assets. This verifies a client playback state, not audible output. The smoke run preceded the final legacy-scene event mapping change; the subsequent Rojo and Lune builds passed. Actual audio on the device, all narration events, the final Studio build, and the published experience remain to be tested. The published experience was not updated by this test.

[משחק פרטי](https://www.roblox.com/games/118015300151543) · [בדיקות ב־GitHub](https://github.com/adarcook/guy-roblox/actions) · [קריינות](VOICE.md)

## Published playtest

On 16.12.2026 at 09:51 Israel time, Roblox Studio published version 7 of the existing private start place `118015300151543` in universe `10788254967`. The build came from commit `187df4b` and matched the locally tested Rojo artifact. Creator Dashboard confirmed the published version and private access. The Roblox game page shows the display name **ממלכת האותיות** and the generated [1920 × 1080 cover](../assets/letter-kingdom-cover.jpg). The previous release is version 6.

The signed-in desktop browser player returned connection error 279. The desktop game page, the cover, and the published version were verified. Joining from the Roblox app and checking cloud saves remain tablet acceptance steps.

[Playtest version history](https://create.roblox.com/dashboard/creations/experiences/10788254967/places/118015300151543/version-history)

## Roblox Studio

From the repository root, use the tools pinned by GitHub Actions. On this desktop their executables are in `%LOCALAPPDATA%\GuyRobloxTools`.

```powershell
$tools = Join-Path $env:LOCALAPPDATA 'GuyRobloxTools'
New-Item -ItemType Directory -Force build | Out-Null
& (Join-Path $tools 'rojo.exe') build default.project.json -o build/playtest.rbxl
& (Join-Path $tools 'lune.exe') run tests/rules.luau
Resolve-Path build/playtest.rbxl
```

Open that local file in Studio and press F5. Use the normal avatar controls to run through the blue and orange flags, follow the coin trail, and interact with the egg nest and purple gate. Use Studio's [Device Simulator](https://create.roblox.com/docs/studio/device-simulator) to select a tablet, switch orientation and repeat with touch emulation. Local Studio sessions start with fresh progress. Verify real DataStore persistence on the private experience after an authorized publication.

On 16.12.2026, Roblox Studio 0.751 completed a client/server smoke test in the iPad Air 5th Generation profile. The driver moved the avatar to interaction points and activated the existing hatchery and gate prompts in the Roblox client. Output showed six passing steps covering spawn and counters, an unaffordable egg, two flags with duplicate rejection, 16 coin pickups plus a single Hebrew lion reward, both paid hatches with final speed 25, and the lion adventure with a return to the running island. The iPad HUD and movement controls were also inspected in landscape and portrait.

To repeat the scripted check, build the place as above, run the following command, then open **build/studio-smoke.rbxl** in Studio. Choose **Window → Output** and press **Play**. The test prints six GUY_STUDIO_PASS lines and ends the session. Use **build/playtest.rbxl** for ordinary play.

```powershell
& (Join-Path $tools 'lune.exe') run tests/studio/build.luau
```

Rojo 7.7.1 and Lune 0.11.1 also built the place, compiled 15 scripts and passed the simulator rules and 46 adventure transitions. The physical tablet, cloud saves and approved narration playback still require the private Playtest.

## בדיקת אי הריצה בטאבלט

מריצים אחרי אישור פרסום ל־Guy Playtest הפרטי, בחשבון מורשה ובשרת חדש. רושמים דגם, כיוון מסך, גרסת משחק, ומה גיא מצא בעצמו.

1. להיכנס לאורך ולרוחב. לבדוק שהדמות מופיעה בכיכר, המונים בעברית קריאים, הג'ויסטיק נגיש והמצלמה נוחה גם בריצה.
2. לרוץ קודם דרך הדגל הכחול ואז דרך הכתום. בכל מעבר המהירות אמורה לעלות ב־1. להישאר על אותו דגל ולוודא שהמהירות נשארת קבועה. לרוץ ביניהם עד שהשינוי מורגש.
3. לעקוב אחר המטבעות. כל מטבע נעלם ומוסיף 2. לעבור ליד אריה, בלון וגמל. בכל גילוי מופיעים האות והמילה ומתקבלים 3 מטבעות בפעם הראשונה. לחזור לפריט ולוודא שהמילה חוזרת והיתרה נשארת קבועה.
4. לגשת לביצים ולהקיש על ההנחיה. עם פחות מ־10 מטבעות מופיע מחיר והיתרה נשארת קבועה. הביצה הראשונה עולה 10 ומוסיפה אריה ו־3 למהירות. השנייה עולה 22 ומוסיפה גמל ו־4 למהירות. לבדוק שהחיה האחרונה עוקבת אחרי גיא.
5. דרך השער הסגול לפתוח את ממלכת האותיות, לשחק בשלב האריה ולחזור דרך ״אי הריצה״. לוודא שהמצלמה, התנועה והחיה חוזרות.
6. לצאת ולהיכנס לשרת חדש. לבדוק שהמטבעות שכבר נאספו נשארים אסופים, היתרה, המהירות והחיה נשמרו, והאוסף הישן עדיין זמין.
7. אחרי הוספת מזהי הקריינות והענקת גישה לחוויה, להאזין לאריה, בלון וגמל. לבדוק שההקלטה מתאימה לפריט ושכפתור ״שמע שוב״ משמיע אותה שוב. לתעד אם גיא ביקש עזרה ואיזה חלק רצה לשחק שוב.


## בדיקות ממלכת האותיות

15.12.2026 — ב־Studio מקומי נצפו מסך הבית, בחירת האריה וקפיצה עד להצלחה, הפרחת בלונים, רכיבה בשלוש תחנות, שאלות חזרה ומסכי הצלחה. בלון אמצעי חזר בטעות לתצוגה. תיקון המערך נבדק ב־Lune. שמירה בענן, שמע וטאבלט דורשים אימות נוסף. התסריט נמצא ב־[VOICE](VOICE.md).

## בדיקת טאבלט עם מבוגר
- [ ] לרשום תאריך, גרסת Place, דגם, גרסת Roblox, חשבון בדיקה ללא פרטים מזהים ותוצאה לכל סעיף.
- [ ] להיכנס בחשבון מורשה ולבדוק לאורך ולרוחב שהעברית תקינה, כפתורי בית ושמע גלויים ואין תקיעות.
- [ ] לגעת בתיבה סגורה ואז בשער א. לבחור פיל, לוודא עידוד ללא איבוד התקדמות, לבחור באריה ולגעת בו לקפיצה.
- [ ] לפתוח ב. להפריח קודם את האמצעי, לוודא שנעלם מיד ושהשניים האחרים נשארים. לסיים בכל סדר ולזהות את האריה.
- [ ] לפתוח ג. לבחור גמל, לגעת בשלושה כוכבים ולענות על החזרה. לבדוק כוכבים, אוסף, חזרה לשלב קודם ובית באמצע שלב.
- [ ] לצאת ולהיכנס לשרת חדש. לוודא שלושה פריטים ושלושה שערים פתוחים. לבדוק עם חשבון מורשה שני שהאוספים נפרדים.
- [ ] לבדוק מוזיקה ואפקטים בעוצמות 0, 1, 2. אחרי חיבור הקריינות לבדוק כל מילה, שמע חוזר, הגייה וקצב ללא קריאה או מיקרופון.
- [ ] לצפות אם גיא מוצא לבד את השער, נהנה ורוצה לחזור. לתעד איפה ביקש עזרה.
