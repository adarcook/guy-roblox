# קריינות עברית לגיא

[voice.json](../voice.json) הוא המקור היחיד לטקסטים. לכל id ב־Levels מוסיפים ארבע שורות עם הסיומות find, play, retry, won. בדיקות Actions משוות את המפתחות לשלבים. כפתור שמע חוזר על ההוראה גם אחרי טעות. בלי מזהה נשארת ההתנהגות השקטה.

## הפעלה ראשונה ב־Windows

השתמשו במשתמש רגיל, בעותק מהימן של הפרויקט וב־PowerShell משורש המאגר. Git ו־Python 3.12 של Mosaic נדרשים. אין להריץ קוד מענף של תורם. אין צורך במיקרופון, שכפול קול או פתיחת פורט.

לפי [סקריפט Mosaic](https://github.com/adarcook/mosaic-android/blob/main/scripts/prepare_voice_poc.py) ו[ממשק BlueTTS המקובע](https://github.com/maxmelichov/BlueTTS/tree/0e38dbf08ed53f85863d1eab092bd9572c53a503), חפשו בסביבת Mosaic את python.exe ואת תיקיית blue עם משקלי ONNX, stats.npz ותיקיית voices. הנתיבים אינם ידועים מראש. אם ההתקנה שונה, עצרו ובדקו את הגרסה לפני התקנה או הורדה. המתאם מחפש את RenikudPlus של Mosaic במטמון המקומי בלבד. אין הבטחה להאצת GPU.

```powershell
git status -sb
$py = Read-Host 'Full path to Mosaic python.exe'
$env:GUY_BLUE_DIR = Read-Host 'Full path to blue model directory'
& $py -c "import blue_onnx, soundfile, huggingface_hub; print(blue_onnx.__file__)"
Test-Path (Join-Path $env:GUY_BLUE_DIR 'voices/libri_male_6209.json')
& $py -m unittest discover -s tests
& $py scripts/voice.py --level lion
```

ודאו שהייבוא הצליח, הבדיקה מחזירה True והבדיקות עברו. הפקודה האחרונה מפיקה מקומית בלבד. האזינו לארבעת הקבצים לפי הנתיבים המודפסים. בדקו א׳, אריה, ניקוד, קצב, עוצמה והנחיית הכפתור. הריצו שוב ובדקו שזמני הקבצים לא השתנו. לפני שינוי קול או מודל יש לגבות ולהחליף את תיקיית המטמון, שמפתחותיה מבוססים על הטקסט בלבד.

## ניסוי העלאה מוגבל

נדרש אישור זכויות לקול ולשימוש ב־Roblox גם כש[המודל](https://huggingface.co/notmax123/BlueTTS2.5-onnx) מסומן MIT. תעדו מקור, רישיון ותאריך אישור. אמתו ב־Creator Dashboard את הבעלים של Universe 10788254967 ואת הרשאת השימוש בחוויה. השתמשו באותו יוצר ובמפתח נפרד עם assets Read/Write בלבד, מוגבל ככל האפשר בזמן וברשת. אין להשתמש במפתח פרסום המקום. אין להפוך שמע לציבורי.

לפי [Assets API](https://create.roblox.com/docs/cloud/guides/usage-assets) מעלים WAV אחד בכל בקשה, עד 20MB ושבע דקות. המכסה המתועדת היא 10 בחודש ללא אימות מזהה או 100 עם אימות. שינוי טקסט יוצר נכס חדש. בדקו יתרה בפועל לפני הפעלה. 22 אותיות ו־3 שורות כלליות דורשות עד 91 נכסים לפני תיקונים.

רק אחרי אישור העלאה, הזינו userId או groupId של הבעלים בפורמט המבוקש. אין להזין Universe ID במקום מזהה הבעלים.

```powershell
$env:GUY_OWNER = Read-Host 'Verified owner as userId:NUMBER or groupId:NUMBER'
$env:GUY_ASSET_KEY = [Net.NetworkCredential]::new('', (Read-Host 'Assets key' -AsSecureString)).Password
& $py scripts/voice.py --level lion --upload
```

אם מתקבל Pending, המתינו והריצו שוב. מספר הפעולה נשמר. לאחר אישור כל הארבעה מתקבלת מפה חלקית ב־%LOCALAPPDATA%\GuyVoice\Voices.luau. ודאו שהמפה עדכנית ושהנכסים מותרים [לחוויה](https://create.roblox.com/docs/audio/assets). נסו אותה ב־Studio בעותק בדיקה של המשחק באמצעות החלפת תוכן מודול Voices בלבד. אין לדרוס מפה מלאה במפה חלקית. בדקו בחירה שגויה, שמע חוזר, קפיצה, זכייה ומעבר. בטאבלט בחשבון של גיא בדקו גם הרשאות, קריאות הכפתורים, איזון עם המוזיקה וקטיעת קול ישן. בדיקה במשחק שפורסם דורשת אישור פרסום נפרד.

## מעקב אוטומטי

רק אחרי ניסוי מוצלח, אישור מכסה והרשאות, וכאשר הקטלוג כבר ב־main מוגן. הגדירו Git עם הרשאת Contents לקריאה ולכתיבה במאגר גיא בלבד, ללא הרשאות ניהול או workflows. הריצו מופע יחיד.

```powershell
& $py scripts/voice.py --watch --upload
```

עוצרים ב־Ctrl+C ומנקים את המפתח בחלון הנוכחי.

```powershell
Remove-Item Env:GUY_ASSET_KEY -ErrorAction SilentlyContinue
```

הגשר בודק את main כל שתי דקות, קורא JSON בלבד ומפעיל קוד מקומי שנבדק. הוא לא מבצע checkout או pull. אין Runner מקומי כללי שיכול לקבל [משימות לא מהימנות](https://docs.github.com/en/organizations/managing-organization-settings/disabling-or-limiting-github-actions-for-your-organization). Actions ממשיך לבדוק PR בענן. הגשר מייצר ענף codex/voice- לפי גרסת main ורק Voices.luau משתנה בו. פתחו PR לביקורת. אין מיזוג אוטומטי. מיזוג ל־main מפעיל את הפרסום הקיים. עד אז המשחק ממשיך עם המפה הקודמת.

גבו את %LOCALAPPDATA%\GuyVoice כולל קובצי JSON. אין לסנכרן מפתחות או שמע ל־Git. בכשל הפקה בדקו את סביבת Mosaic והמטמון. ב־403 בדקו הרשאות, ב־429 בדקו מכסה. אם תוצאת POST אינה ידועה, אין למחוק מצב או לשלוח שוב לפני בירור בלוח היוצר. אם אין נכס בוודאות, הסירו רק את קובץ המצב הרלוונטי אחרי גיבוי. בדחייה או במצב ביקורת לא מוכר הגשר נעצר. בדקו את הנכס לפני הפעלה מחדש. המפה מסתמכת על אישורים שמורים ואינה מזהה ביטול הרשאה מאוחר.
