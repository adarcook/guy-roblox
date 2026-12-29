# Guy's Letter World — ממלכת האותיות

Private Guy Playtest. Explore the existing island, collect coins and approach glowing Hebrew letters to practice recognition. Correct answers reveal the item and award coins; the animal most recently rescued follows the player. The purple gate retains the original adventures.

[Play with an authorized account](https://www.roblox.com/games/118015300151543) · [Playtest checklist](docs/PLAYTEST.md) · [Hebrew narration](docs/VOICE.md)

## חזון ותוכנית פיתוח — 29.12.2026

היעד: משחק הרפתקאות חברתי ברובלוקס ללימוד קריאה בעברית, תחילה עבור גיא ובהמשך עבור ילדים נוספים, בשיתוף קלינאית תקשורת. זהו אפיון עתידי, לא תיאור של יכולות שכבר מומשו.

### מסלול לימודי
- עולם 1: הכרת כל 22 האותיות. הורה או קלינאית בוחרים את קבוצת האותיות לתרגול, כולל אפשרות לבחור את כולן. הילד מגלה אותיות תוך כדי חקירה; אין חובה להתקדם לפי סדר האלפבית.
- עולם 2: ניקוד ותרגול צלילים; סדר מוצע שווא, פתח וקמץ, בכפוף לאישור הקלינאית.
- עולם 3: שילוב אותיות וניקוד לקריאת מילים פשוטות חד-הברתיות. עולמות נוספים יוגדרו בהמשך.
- יש להבחין בין גילוי, תרגול ושליטה. הקריטריונים הלימודיים, האותיות הסופיות והגיית שווא יוגדרו עם הקלינאית; אין להציג הצלחה במשחק כאבחון קליני.

### עולם 1 וחוויית משחק
- עולם גדול ועשיר בתוכן, עם חקירה חופשית, מקומות מסתור, חידות, אוצרות, קרבות ובוסים. גודל לבדו אינו מספיק.
- לולאה מוצעת: חקירה, גילוי אות, תרגול קולי קצר, פתיחת דרך או יכולת, שימוש בה להמשך ההרפתקה. חיות הקשורות לאותיות הן אפשרות, לא מנגנון סופי; יש לבחון חלופות בעקבות חוסר העניין של גיא.
- כל פעולה חיונית נגישה ללא קריאה: הקראה בעברית, סמלים, הדגמה ואפשרות לשמוע שוב. שימוש בתשתית BlueTTS ובמיפוי השמע הקיימים; אימות האזנה בפועל.
- מולטיפלייר הוא דרישת יסוד: משימות משותפות לצד יעדי תרגול והתקדמות אישיים, גם כאשר ילדים מתרגלים אותיות שונות. אין להסתמך על צ'אט חופשי; הגדרות מבוגר, פרטיות ובטיחות ילדים דורשות אפיון לפני פתיחה לציבור.
- שמירת התקדמות קיימת, התאמה לטאבלט ותגמולים בעלי ערך משחקי.

### סדר פיתוח
1. משימה ראשונה ל-30.12: לבדוק את הקוד והתשתית הקיימים מול גרסה 48, ולהגדיר מקור נתונים אחד לאותיות ולבחירת יעדי תרגול אישיים. לממש שינוי קטן ובר-בדיקה בלבד, ללא שינוי מפה או מנגנון שמירה בלתי הפיך. לבדוק בחירת קבוצות שונות, כל האותיות, קלט לא תקין ותאימות להתקדמות קיימת. אם מנגנון הרשאת מבוגר אינו מוגדר, לא להציג מסך רגיל כמוגן.
2. לאפיין ולבנות אזור הרפתקה ראשון איכותי, עם לולאת גילוי מלאה והקראה. סוג האזור, החיות והיכולות עדיין פתוחים להחלטה.
3. לבדוק משחק משותף בשני לקוחות בעלי יעדי תרגול שונים, תגמולים ללא כפילות ושמירת התקדמות נפרדת. לתכנן את ההפרדה בין מצב משותף ואישי כבר במשימה הראשונה.
4. להרחיב את העולם והתוכן רק לאחר בדיקת החוויה הראשונה. יעד מוצע: כ-20 דקות משחק מרצון, לא סף קליני ולא התחייבות.
5. אימות: Rojo, Lune, Python רלוונטי, Studio יחיד ומרובה לקוחות, בדיקה חזותית, האזנה וטאבלט לפי השינוי. בדיקת הנאה עם גיא ואישור תוכן לימודי עם הקלינאית.

### גבולות עבודה
גרסה 48 היא בסיס העבודה המתועד בענף הנוכחי. איחוד הענפים הוא משימה טכנית נפרדת, ואינו תנאי לאפיון. אין למזג ל-main, לפרסם או לשנות קוד במסגרת עדכון התכנון הזה. אין ליצור מאגר או תשתית מקבילים. משימות עתידיות יישענו על סעיף זה ועל כללי AGENTS.md; יש לאמת את בסיס העבודה לפני כל שינוי.

## Build and verify

Use Rojo 7.7.1 and Lune 0.11.1 on PATH. Run from the repository root.

```powershell
New-Item -ItemType Directory -Force build | Out-Null
rojo build default.project.json -o build/playtest.rbxl
lune run tests/rules.luau
python -m unittest discover -s tests
```

Open `build/playtest.rbxl` in Roblox Studio and press F5. Local Studio progress lasts for the session. The published private place uses the existing `GuyCollection_v1` DataStore. GitHub Actions builds the place and runs tests on PRs. The existing guarded publication step runs on main.

## Game and data

`SimulatorConfig.luau` owns the economy and positions. `Simulator.luau` preserves earlier training, coin and egg progress, and records recognition successes and repeat rewards. `Session.server.luau` owns server validation and the existing cloud save; Studio never accesses it. The original adventures and collection remain available through the gate. The client uses `Art.luau` for existing animal models and `voice.json` for reviewed narration IDs.

## פיתוח מקומי ב־Windows

המאגר: https://github.com/adarcook/guy-roblox · העותק שנבדק במחשב: `C:\Users\orele\git-workspaces\guy-roblox` · ענף העבודה הנוכחי: `codex/first-playable-world`. יש בו שינויים מקומיים שטרם נשמרו ב־Git; בדקו `git status` לפני משיכה ואל תדרסו אותם.

```powershell
cd 'C:\Users\orele\git-workspaces\guy-roblox'
git status --short --branch
git pull --ff-only origin codex/first-playable-world
$tools = Join-Path $env:LOCALAPPDATA 'GuyRobloxTools'
& (Join-Path $tools 'rojo.exe') --version
New-Item -ItemType Directory -Force build | Out-Null
& (Join-Path $tools 'rojo.exe') build default.project.json -o build/playtest.rbxl
```

נדרשת Rojo 7.7.1; קובץ ההגדרות הוא `default.project.json`. אם Git מסרב למשוך בגלל שינויים מקומיים, יש לשמור אותם ב־commit או לטפל בהתנגשות לפני המשיכה. אין למזג ל־main ללא אישור פרסום: תהליך GitHub הקיים עשוי לפרסם אוטומטית מ־main.

פתחו ב־Studio דרך File → Open from File את `build/playtest.rbxl`, לא את המקום המקוון. לחצו Play או F5; Stop מסיים את הבדיקה. כדי לעבוד בסנכרון חי, הפעילו ב־PowerShell נוסף מתוך אותו מאגר:

```powershell
& (Join-Path $env:LOCALAPPDATA 'GuyRobloxTools\rojo.exe') serve default.project.json
```

בחלון המקומי בלבד פתחו את תוסף Rojo ב־Studio, התחברו לכתובת שהוא מציג (ברירת מחדל `localhost:34872`) ואשרו את השינויים המוצגים. הסנכרון עשוי להחליף אובייקטים בשירותים שממופים בקובץ הפרויקט; אין לחברו למקום המקוון או לעותק עם שינויים שלא נשמרו. לעצירה התנתקו בתוסף ולחצו Ctrl+C בחלון PowerShell. לאחר שינויים ניתן גם לבנות מחדש ולפתוח מחדש את קובץ ה־rbxl במקום סנכרון חי.

ב־Studio פתחו Window → Output ללוגים ושגיאות, ובחרו Device Simulator ו־iPad Air 5th Generation, לאורך ולרוחב. בדקו תנועה, מטבעות, אותיות, גודל הדגמים, תשובה שגויה ונכונה ותרגול חוזר. האזינו לקריינות ולחצו על כפתור השמע בכל אתגר; הודעות `Narration loading`, `Narration playing state` או אזהרת הרשאה מופיעות ב־Output. מזהי השמע והנחיות הרשאה נמצאים ב־[VOICE](docs/VOICE.md); מצב `IsPlaying` אינו הוכחה ששמע נשמע בפועל.

ב־Studio הקוד משבית את DataStore גם אם API Services מופעלים: כל הרצה מתחילה כשחקן חדש ונתוני מטבעות, חיות והתקדמות אינם נשמרים בין הרצות. בדיקת שחזור של מצב קיים נעשית כעת בבדיקות Lune באמצעות נתוני דמה, לא באמצעות נתוני גיא האמיתיים. בדיקת שמירה בין כניסות אמיתיות דורשת סביבת בדיקה נפרדת או אישור מפורש לאחר בדיקה מקומית; אין לפרסם לשם כך ללא אישור. אחרי משיכת שינויים מ־GitHub יש להריץ שוב את פקודת ה־build או להניח ל־Rojo לסנכרן ולבדוק מחדש.
