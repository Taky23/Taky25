namespace FeliratFordito;

internal static class HelpText
{
    public const string Text = """
FELIRAT FORDÍTÓ – HASZNÁLATI ÚTMUTATÓ

Mit csinál?
A program a képernyőn figyeli a játék angol feliratát, elolvassa, a DeepL-lel lefordítja magyarra, és a magyar szöveget egy sávban kiírja a játék fölé. A játékhoz NEM nyúl: nem módosít fájlt, és nem olvas a játék memóriájából, csak a képernyőt nézi, ugyanúgy, mint egy felvevőprogram.

═══════════════════════════════════════
GTA V ENHANCED – GYORS KEZDÉS (5 perc)
═══════════════════════════════════════
1) DeepL-kulcs beírása (1. lépés lent).
2) GTA V: Beállítások → Grafika → Képernyő típusa (Window Mode): „Windowed Borderless”.
   Beállítások → Kijelző → Feliratok: Be.  A játék nyelve: English.
3) A programban: „GTA V Enhanced (sztorimód) – automatikus beállítás” gomb.
4) Játék közben, amikor felirat van a képernyőn: „Próba egy képpel”. Ha működik:
5) Ctrl+Alt+T, és mehet a játék. A felirat és a küldetés-utasítások (pl. „Go to…”) is magyarul jelennek meg.
A sztorimódban a program a játékhoz nem nyúl, csak a képernyőt olvassa.

═══════════════════════════════════════
1. LÉPÉS – INGYENES DEEPL-KULCS (egyszer kell)
═══════════════════════════════════════
1) Nyisd meg böngészőben: deepl.com/pro-api
2) Válaszd a „DeepL API Free” csomagot (0 €), és regisztrálj.
3) A DeepL bankkártyát kér az ellenőrzéshez. Az ingyenes csomagért NEM von le pénzt.
4) Belépés után: a jobb felső sarokban Fiók (Account) → „API Keys & Limits” fül → másold ki a kulcsot. Az ingyenes kulcs végén „:fx” van.
5) Másold be a programba az „1. DeepL-kulcs” mezőbe, és nyomd meg a „Kulcs ellenőrzése” gombot. Ha zöld szöveg jelenik meg, minden rendben.

Ingyenes keret: havi 500 000 karakter. Ez nagyjából 15–25 óra játékra elég. A program minden feliratot megjegyez, és ugyanazt nem fordítja le kétszer, így spórol.

═══════════════════════════════════════
2. LÉPÉS – A JÁTÉK BEÁLLÍTÁSA
═══════════════════════════════════════
• A játék ABLAKOS KERET NÉLKÜLI (Borderless / Windowed Borderless) módban fusson.
  A „kizárólagos teljes képernyő” (Fullscreen) fölé a Windows nem enged rajzolni.
  GTA V: Beállítások → Grafika → Képernyő típusa: „Windowed Borderless”.
• Legyen BEKAPCSOLVA a felirat a játékban.
  GTA V: Beállítások → Kijelző → Feliratok: Be.
• A játék nyelve angol legyen.

═══════════════════════════════════════
3. LÉPÉS – ANGOL SZÖVEGFELISMERŐ A WINDOWSBAN
═══════════════════════════════════════
A program a Windows beépített szövegfelismerőjét (OCR) használja. Angol szöveghez az angol OCR kell.
A Beállítások fül alján látod, melyik van telepítve. Ha nem zöld pipa van ott:

A) Egyszerű módszer:
   Windows Gépház → Idő és nyelv → Nyelv és régió → Nyelv hozzáadása → „English (United States)”.
   (A megjelenítési nyelvet NEM kell átállítani, maradhat magyar.)
B) Gyors módszer (rendszergazdai PowerShell):
   Start menü → írd be: PowerShell → jobb klikk → Futtatás rendszergazdaként, majd:
   Add-WindowsCapability -Online -Name "Language.OCR~~~en-US~0.0.1.0"
Utána indítsd újra a Felirat Fordítót.

═══════════════════════════════════════
4. LÉPÉS – A FELIRAT HELYÉNEK KIJELÖLÉSE (egyszer kell)
═══════════════════════════════════════
1) Indítsd el a játékot, és várd meg, amíg felirat van a képernyőn (pl. egy átvezető videóban).
2) Nyomd meg: Ctrl+Alt+R (vagy a „Terület kijelölése” gombot).
3) Elsötétül a képernyő. Húzz egy téglalapot az egérrel a felirat helye köré.
   TIPP: legyen kicsit nagyobb, mint a felirat: kb. 2–3 sor magas, és a teljes feliratszélesség.
   GTA V-ben a felirat alul középen van.
4) Kész, a program megjegyzi. Felbontásváltás után jelöld ki újra.
GTA V-hez ezt nem kell kézzel csinálni: elég a „GTA V Enhanced (sztorimód) – automatikus beállítás” gomb.

═══════════════════════════════════════
5. LÉPÉS – PRÓBA ÉS INDÍTÁS
═══════════════════════════════════════
• „Próba egy képpel”: amikor felirat van a képernyőn, nyomd meg. Megmutatja, mit olvasott, és mi lett belőle magyarul.
  A „Amit a program lát” képen a betűknek feketén kell látszaniuk fehér alapon.
• Indítás és leállítás: Ctrl+Alt+T, játék közben is működik.
• A magyar felirat kb. fél másodperc múlva jelenik meg, és eltűnik, amikor az angol eltűnik.

═══════════════════════════════════════
BEÁLLÍTÁSOK
═══════════════════════════════════════
• Hol jelenjen meg: az angol fölött, az angol helyén (eltakarja), vagy alatta.
• Betűméret és háttér-átlátszatlanság: ízlés szerint.
• „Csak a világos (fehér) betűket olvassa”: a játékok felirata általában fehér. Ez az opció kiszűri a hátteret, ezért pontosabb. Hagyd bekapcsolva.
• Fényesség-küszöb (alap: 165): ha a program nem talál szöveget, vedd LEJJEBB (pl. 140). Ha világos háttér előtt szemetet olvas, vedd FELJEBB (pl. 190).

═══════════════════════════════════════
GYAKORI GONDOK
═══════════════════════════════════════
• Nem jelenik meg a magyar sáv → a játék nem keret nélküli ablakban fut (2. lépés).
• „Nem találtam szöveget” → nincs felirat a képernyőn, rossz a terület, vagy vedd lejjebb a fényesség-küszöböt.
• Furcsa, hibás angol szöveget olvas → jelöld ki pontosabban a területet, telepítsd az angol OCR-t (3. lépés), vagy állíts a küszöbön.
• „Hibás DeepL-kulcs” → másold be újra a kulcsot. Az ingyenes kulcs végén „:fx” van.
• „Elfogyott a havi keret” → a következő hónap elején újraindul a 500 000 karakter.
• A Ctrl+Alt+T nem működik → egy másik program használja ezt a gombkombinációt. Használd a gombokat a programban.
• Windows-figyelmeztetés indításkor („A Windows megvédte a számítógépet”) → „További információ” → „Futtatás mindenképp”. A program nincs aláírva, ezért jelenik meg ez az üzenet.

═══════════════════════════════════════
BIZTONSÁG ÉS ONLINE JÁTÉK
═══════════════════════════════════════
A program nem módosítja a játékot, és nem olvas a memóriájából, csak képernyőképet készít, ugyanúgy, mint a felvevőprogramok (pl. OBS). 100%-os garanciát egy online játéknál senki nem adhat, de ez a módszer nem nyúl semmihez, amit a csalásvédelmek figyelnek.
A DeepL-kulcsod csak a saját gépeden tárolódik: %AppData%\FeliratFordito\beallitasok.json

PS5-ön (pl. GTA VI): futtasd a játékot a PC-n a PS Remote Play programmal, és a Remote Play ablakában jelöld ki a felirat helyét.
""";
}
