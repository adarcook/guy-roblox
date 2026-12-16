# Guy Playtest

[משחק פרטי](https://www.roblox.com/games/118015300151543) · [בדיקות ב־GitHub](https://github.com/adarcook/guy-roblox/actions) · [קריינות](VOICE.md)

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

The 16.12.2026 Windows check built the place with Rojo 7.7.1, compiled 15 scripts in Lune 0.11.1, constructed the island using Lune's Roblox instances, and passed the simulator progression and save/restore rules and all 46 existing adventure transitions. Desktop Studio play, mobile emulation, live persistence, authorized narration playback and physical tablet acceptance remain pending. Lune does not run Roblox's client, physics or network services.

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
