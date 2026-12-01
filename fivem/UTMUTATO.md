# Hot Pursuit FiveM-szerver – útmutató

**Versenyzők vs. rendőrök**, 5 perces körökben, a teljes térképen, véletlen kezdőpontokkal.
A versenyzőknek 5 percig kell túlélniük, a rendőröknek mindenkit el kell kapniuk.

---

## 1. Ami kell hozzá (minden ingyenes)

- **GTA V Legacy** a PC-n. A FiveM jelenleg a GTA V **Legacy** verzióján fut. Steamen ez külön tétel („Grand Theft Auto V Legacy”). Ha csak az Enhanced van fent, telepítsd mellé a Legacy-t is.
- **FiveM kliens:** fivem.net → Download. Ezzel csatlakoztok a szerverhez (te is és a haverok is).
- **Cfx.re-fiók és szerverkulcs:** portal.cfx.re → bejelentkezés → **Server Registration Keys** → új kulcs. Ingyenes.
- **7-Zip** a szerverfájlok kicsomagolásához.

## 2. A szerver telepítése a gépedre

1. Hozz létre egy mappát, pl. `C:\FiveM\server`.
2. Töltsd le a Windowsos szerverfájlokat: keresd rá a „FiveM server artifacts windows” kifejezésre, vagy nyisd meg a `runtime.fivem.net/artifacts/fivem/build_server_windows/master/` oldalt, és töltsd le a **legfrissebb ajánlott** (recommended) verzió `server.7z` fájlját.
3. Csomagold ki a `C:\FiveM\server` mappába.
4. Indítsd el az **FXServer.exe**-t. Megnyílik egy fekete ablak és a böngészőben a **txAdmin** (ha nem nyílik meg: `http://localhost:40120`).
5. A txAdminban:
   - írd be a fekete ablakban látható **PIN-kódot**, és lépj be a Cfx.re-fiókoddal;
   - adj nevet a szervernek;
   - **Popular Recipes → CFX Default**;
   - illeszd be a **szerverkulcsot** (1. pont);
   - nyomd végig a telepítést, a végén a szerver elindul.
6. A txAdmin megmutatja, hova telepítette a szerver adatait (pl. `C:\FiveM\txData\CFXDefault_xxxx\`). **Ez a szervermappa.**

## 3. A Hot Pursuit telepítése

1. A repó `fivem/resources/` mappájából másold be a **`hotpursuit`** és a **`hp_cars`** mappát a szervermappa `resources` mappájába.
2. Nyisd meg a szervermappában a **`server.cfg`** fájlt (Jegyzettömbbel), és a többi `ensure` sor **után** írd be:
   ```
   ensure hp_cars
   ensure hotpursuit
   ```
3. A txAdminban: **Restart Server**.
4. Indítsd el a FiveM-et → **F8** → írd be: `connect localhost` → Enter.

## 4. A haverok csatlakozása

**A) Portnyitás (a legjobb):**
1. Nézd meg a géped helyi IP-címét: Start → `cmd` → `ipconfig` → IPv4-cím (pl. `192.168.1.50`).
2. A router beállításaiban (általában `192.168.1.1` vagy `192.168.0.1`, a jelszó a router alján van) a **Port Forwarding / Porttovábbítás** menüben irányítsd a **30120**-as portot (**TCP és UDP**) erre a címre.
3. A Windows tűzfal első indításkor rákérdez az FXServerre: engedélyezd.
4. Nézd meg a nyilvános IP-címedet (pl. a whatismyip.com oldalon), és küldd el a haveroknak.
5. A haverok a FiveM-ben: **F8** → `connect A_TE_IP_CÍMED:30120`.

**B) Ha a portnyitás nem megy** (pl. a szolgáltató nem engedi): az ingyenes **Radmin VPN** vagy **ZeroTier** program egy közös virtuális hálózatot csinál. Mindenki felteszi, belép ugyanabba a hálózatba, és a haverok a te VPN-es IP-címedre csatlakoznak (`connect VPN_IP:30120`).

## 5. Játék

| Parancs (chat: **T**) | Mit csinál |
|---|---|
| `/versenyzo` vagy `/rendor` | Csapatválasztás (a következő körtől) |
| `/autok` | Autólista |
| `/auto 3` | A 3. autó választása |
| `/teszt 3` | A 3. autó kipróbálása kör nélkül (handling teszteléséhez) |
| `/uldozes` | Üldözés (kör) indítása |
| `/stop` | Kör leállítása |
| `/pont` | Pontállás |
| `/karakter` | Karakterkészítő (kör közben nem) |
| `/garazs` | Autók lehívása a saját tuningoddal |
| `/dv`, `/car <modell>`, `/fix`, `/flip`, `/tpm`, `/heal` | Alap parancsok (körön kívül): autó törlése, lehívása, javítása, visszafordítása, teleport a kijelölt pontra, gyógyulás |
| `/toplista` | Örök ranglista |
| `/traffipax` | Traffipax-rekordok |
| `/palyak`, `/verseny <név>` | Pályák, verseny indítása |
| `/palya uj/cp/visszavon/mentes/megse` | Pályaépítés |
| `/kiszall` | Kiszállás a versenyből |
| **U** (nyomva tartva) | ID-k a fejek fölött + a fent lévők listája (a gomb a FiveM beállításaiban átállítható) |
| `/id` | Saját és a fent lévők ID-ja a chatben |
| `/antilag` | Antilag be/ki: gázelvételkor pukkan és lángot köp a kipufogó (mindenki látja/hallja). Saját hang: `hotpursuit/html/sounds/antilag.ogg` (vagy .mp3/.wav) |
| `/idojaras nap` | Időjárás mindenkinél (nap, tiszta, felhos, borus, kod, eso, vihar, ho) |
| `/hp` | Súgó |

**Szabályok:**
- **Ha a kör indulásakor autóban ülsz, azzal az autóval indulsz** (a tuningjával együtt), pl. amit a `/garazs`-ból hívtál le. Ha nem ülsz autóban, a `/auto`-val kiválasztott autó jön. Rendőrként csak rendőrautóval.
- A versenyzők egy véletlen helyen kezdenek. A rendőrök **120–200 méterrel** arrébb, és **3 mp-cel később** indulhatnak.
- A rendőrök a **versenyautók közül is választhatnak** (`/autok` lista 4-től), és ha egy versenyautóban ülnek a kör indulásakor, azzal indulnak.
- A versenyzők helye **30 másodpercenként felvillan** a rendőrök térképén, **180 m-en belül** pedig folyamatosan látszik. A versenyzők is látják a közeli rendőröket.
- **BUSTED:** ha a versenyző **3 másodpercig szinte áll** egy rendőr 10 méteres körzetében (a képernyőn piros csík jelzi), elkapták. Ha az autója összetörik, vagy meghal, kiesik.
- Ha egy rendőr meghal, újraéled a versenyzők közelében egy új autóval.
- **Pontok:** a versenyző 1 pontot kap minden túlélt másodpercért, és +200-at, ha megússza. A rendőr +150-et kap minden elkapásért, és +100-at, ha mindenkit elkaptak.
- A kör végén eredményjelző jön. Új üldözés: `/uldozes`. (Ha a következő kör magától induljon: `config.lua` → `Config.AutoNextRound = true`.)

Minden szám a `hotpursuit/config.lua` elején átállítható (körhossz, késés, távolságok, jelzések gyakorisága, pontok).

## 5/A. NPC-k kikapcsolása

A Hot Pursuit magától kikapcsolja a gyalogosokat, a forgalmat és az NPC-rendőröket (`Config.NoNPCs`).
A legtisztább, ha a szerver eleve nem hoz létre NPC-ket. Ehhez a `server.cfg`-be (CFG Editor) írd be ezt a sort is:
```
set onesync_population false
```
A parkoló autók maradnak. Ha azokat is ki akarod szedni: `config.lua` → `Config.NoParkedCars = true`.

## 5/B. Karakterkészítő

**Új, saját karakterkészítő: `hp_karakter`** (ajánlott). Másold a `hp_karakter` mappát a `resources`-ba, és a `server.cfg`-ben a `hotpursuit` elé: `ensure hp_karakter`. Fülek: Alap, Arc (20 csúszka), Haj, Smink és bőr, Ruhák, Kiegészítők; kamera: Arc / Felsőtest / Egész alak; egérhúzással forgatható. Ha fent van, a Hot Pursuit ezt használja; a régi fivem-appearance ezután elhagyható.

### A régi (fivem-appearance)

A szerver a **fivem-appearance** nevű ingyenes, nyílt forráskódú karakterkészítőt használja.

**Telepítés (egyszer):**
1. Nyisd meg: **github.com/pedr0fontoura/fivem-appearance** → jobb oldalt **Releases** → a legfrissebb kiadásnál töltsd le a **`.zip`** fájlt a mellékletek (Assets) közül.
   Ne a zöld „Code → Download ZIP” gombot használd: abban nincs benne a lefordított menü.
2. Csomagold ki. Egy **`fivem-appearance`** nevű mappát kapsz, benne `fxmanifest.lua` fájllal. Ha más a mappa neve, nevezd át pontosan erre.
3. Másold be a szerver `resources` mappájába.
4. A `server.cfg`-ben a `hotpursuit` **elé** írd be:
   ```
   setr fivem-appearance:locale "en"
   ensure fivem-appearance
   ```
   Így néz ki a vége:
   ```
   setr fivem-appearance:locale "en"
   ensure fivem-appearance
   ensure hp_cars
   ensure hotpursuit
   ```
5. txAdmin → **Restart**.

**Használat:**
- **Első belépéskor magától megnyílik.** Később: **T** → `/karakter`.
- Nem, arc, haj, smink, ruhák, kiegészítők, tetoválások. A végén **Save** (Mentés).
- A karakter **a saját gépeden** mentődik, és mindenhol azzal jelensz meg: gyülekezőhelyen, körben, újraéledéskor.
- Kör közben nem szerkeszthető.
- Ha a karakterkészítő nincs telepítve, a szerver ugyanúgy működik, csak az alap karakterekkel.

## 5/C. Tuning-telep és garázs

**Tuning (csak külső, a teljesítményhez nem nyúl):**
- A térképen **rózsaszín autó ikon** jelzi a tuning-telepeket (a földön nincs jelölő kör, beállsz, és megjelenik az „E: Tuning” felirat) (LS Customs Burton, La Mesa, reptér, Benny's, Paleto Bay, Harmony).
- Állj be autóval a jelölőbe, és nyomd meg az **E** gombot.
- **Modern, egérrel kezelhető felület** fülekkel: **Fényezés**, **Felnik**, **Karosszéria**, **Világítás**, **Egyéb**.
- **Felnik kategóriánként:** Sport, Muscle, Lowrider, SUV, Terep, Tuner, Prémium, Benny's eredeti/egyedi, Open Wheel, Utcai, Pálya; a kategórián belül a felnik nevükkel listázva; egyedi gumi; felniszín.
- Színválasztó színes négyzetekkel, élő előnézet, **egérhúzással forgatható kamera**.
- Gombok: **Mentés**, **Mégse** (vagy Esc), **Gyári**.
- **MENTÉS ÉS KILÉPÉS:** a tuning az autótípushoz mentődik a szerveren, és **mindig így kapod meg**: körben, `/teszt`-nél és a garázsból is.
- Kör közben nem lehet tuningolni.

**Garázs:** a Legion Square-i parkolóban áll egy **garázsos NPC** (kék ikon a térképen). Nézz rá **Alttal** (ox_target), és válaszd a **„Garázs: autó kikérése”** lehetőséget; ox_target nélkül állj mellé, és nyomd meg az **E** gombot. A kiválasztott autó a saját tuningoddal a parkolóban áll ki. Parancs is van rá: `/garazs` (melléd hívja).

**Alt-os „harmadik szem” (ox_target) telepítése:**
1. Töltsd le a legfrissebb kiadást (Releases → Assets → a `.zip`):
   - **ox_lib:** github.com/overextended/ox_lib/releases → `ox_lib.zip`
   - **ox_target:** github.com/overextended/ox_target/releases → `ox_target.zip`
2. Bontsd ki mindkettőt, és a **`ox_lib`** és **`ox_target`** mappát másold a `resources` mappába (bennük közvetlenül `fxmanifest.lua` legyen).
3. A `server.cfg`-ben a `hotpursuit` **elé**:
   ```
   ensure ox_lib
   ensure ox_target
   ```

## 5/C2. Traffipax, örök ranglista, sprintverseny

**Traffipax:** a térképen piros kamera-ikonok. Ha 50 km/h fölött áthajtasz rajta, villan, és kiírja a sebességedet. A leggyorsabb áthaladás **rekordként mentődik**. Lista: `/traffipax`. Új traffipax: `/koord` a helyen, és küldd el a helyet a nevével.

**Örök ranglista:** minden pont (túlélés, elkapás, megúszás, verseny) **szerver-újraindítás után is megmarad**. Lista: `/toplista`.

**Sprintverseny:**
1. Pálya építése (autóval):
   - `/palya uj <név>`: új pálya (a névben ne legyen szóköz és ékezet, pl. `varos_kor`)
   - állj a **rajthoz** → `/palya cp`
   - autózz végig az útvonalon, és minden fordulópontnál `/palya cp` (az **utolsó lesz a cél**)
   - elrontottad? `/palya visszavon`; mentés: `/palya mentes`; elvetés: `/palya megse`
2. Verseny: `/verseny <név>`. Mindenki a rajtrácsra kerül (aki autóban ül, a saját autójával), visszaszámlálás, majd a **sárga útvonalat** és a jelölőket kell követni.
3. Pontok: 1. hely 100, 2. hely 60, 3. hely 40, célba érés +20 (az örök ranglistába is).
4. Egyéb: `/palyak` (lista és rekordidők), `/kiszall` (kiszállás), `/palyatorles <név>`, `/stop` (leállítás).

## 5/C3. Konténeres (exkluzív) autók

5 rejtett konténer (a térképen nem látszanak, `Config.ContainerBlips`): **Ramp Buggy, Zentorno, Rocket Voltic, Vigilante, Ruiner 2000**.
- Gyalog odamész → **E** → hegesztés + minijáték: 3× **SPACE**, amikor a jelölő a zöld mezőben van.
- Siker esetén kiáll az autó, és bekerül a **garázsodba** („Saját konténeres autók”).
- Játékosonként mindegyikből **egy**; feltörés után a konténer **15 percig zárva** (`Config.ContainerCooldown`).
- Ezek az autók nem hívhatók le `/car`-ral, és nincsenek a közös listában. A járműfegyverek tiltva.
- **Mindegyik konténernek 5 lehetséges helye van, és 2 óránként mind az 5 konténer új helyre kerül** (`Config.ContainerMoveInterval`). A helyváltás újraindítás után is folytatódik.
- Helyek, autók: `config.lua` → `Config.Containers`, `Config.ContainerCars`.
- Admin: `/kont` (hol vannak, mikor váltanak), `/konttp <n>` (odateleportál), `/kontmozgat <n> <hely>` (áthelyez, ellenőrzéshez).
- Admin: `/autoelvetel <autó>` (mindenkitől), `/autoelvetel <autó> <ID>` (egy játékostól), `/autoad <autó> <ID>` (odaadja). Az ID-k: `/id`.

## 5/D. Töltőképernyő

A **`hp_loadscreen`** saját töltőképernyőt ad (Hot Pursuit felirat, villogó rendőrfény, tippek, töltőcsík), és **nem látszik rajta a modok listája**.
1. Másold a **`hp_loadscreen`** mappát a `resources`-ba.
2. `server.cfg`: `ensure hp_loadscreen` (bárhová az `ensure` sorok közé).
3. **Saját háttérkép:** tegyél egy képet `hatter.jpg` néven a `hp_loadscreen\hatter\` mappába (ajánlott 1920×1080). Ha nincs kép, a beépített sötét háttér látszik.

## 6. Saját autók hozzáadása

Amíg egy autó modellje nincs betöltve, a szerver a **GTA-s megfelelőjét** adja helyette ugyanazzal a handlinggal (pl. Bolide → Truffade Thrax). Így minden azonnal működik.

**Egy letöltött autó betöltése:**

1. **Ha a letöltésben van „FiveM” mappa** (`stream` és `data` mappákkal):
   - a `stream` mappa tartalmát (`.yft`, `.ytd` fájlok) másold a `hp_cars/stream/<autó>/` mappába;
   - a `data` mappa `.meta` fájljait a `hp_cars/data/<autó>/` mappába.
2. **Ha csak egyjátékos `dlc.rpf` van benne:**
   - telepítsd az ingyenes **OpenIV**-t, és nyisd meg vele a `dlc.rpf`-et;
   - a `x64 → … → vehicles.rpf` belsejéből a `.yft` és `.ytd` fájlokat → `hp_cars/stream/<autó>/`;
   - a `common → data` mappából a `.meta` fájlokat (`vehicles.meta`, `handling.meta`, `carvariations.meta`, `carcols.meta`) → `hp_cars/data/<autó>/`.
3. **A spawn-név beállítása:** nyisd meg a `vehicles.meta`-t, és keresd meg ezt a sort: `<modelName>valami</modelName>`. A `valami` a spawn-név.
   A `hotpursuit/config.lua`-ban az autó sorában írd át erre a `model = '...'` részt. Például:
   ```lua
   { label = 'Bugatti Bolide', model = 'bolide', fallback = 'thrax', class = 'hyper', ... },
   ```
4. **A saját handling bekötése:** ugyanebben a `vehicles.meta`-ban keresd meg a `<handlingId>…</handlingId>` sort, és írd át a mi handlingünk nevére:

   | Autó | handlingId |
   |---|---|
   | BMW M3 Competition (G80) | `HP_M3G80` |
   | BMW M5 Touring | `HP_M5TOURING` |
   | Bugatti Bolide | `HP_BOLIDE` |
   | McLaren P1 GTR | `HP_P1GTR` |
   | Koenigsegg Jesko | `HP_JESKO` |
   | Nissan GT-R R35 Stage 2 | `HP_GTR` |
   | Audi RS Q3 Mansory | `HP_RSQ3` |
   | Toyota Supra Mk5 | `HP_SUPRA5` |
   | Toyota Supra Mk4 | `HP_SUPRA4` |
   | Ford Mustang Boss | `HP_MUSTANG` |
   | Porsche 911 GT3 RS | `HP_GT3RS` |

   Például: `<handlingId>HP_BOLIDE</handlingId>`. A handlingfájlok a `hp_cars/handling/` mappában vannak, ezekhez nem kell nyúlnod.
5. Indítsd újra a szervert (txAdmin → Restart), és a játékban próbáld ki: `/teszt <szám>`.

Az autómappák már elő vannak készítve: `bmw_m3_g80`, `bmw_m5_touring`, `bugatti_bolide`, `mclaren_p1_gtr`, `koenigsegg_jesko`, `nissan_gtr_r35`, `audi_rsq3_mansory`, `toyota_supra_mk5`, `toyota_supra_mk4`, `ford_mustang_boss`, `porsche_911_gt3rs`, `nissan_skyline_r34`.

**Új autó felvétele a listára:** a `config.lua` `Config.RacerCars` listájába írj be egy új sort ugyanígy, vagy szólj, és megírom a handlingjával együtt.

## 7. Handling hangolása

A handling **arcade alapú, de realisztikusabb tapadással** (nem csúszkál magától, jól gyorsul), kategóriánként (`hyper`, `sport`, `wagon`, `suv`, `cop`), és autónként finomítható a `tune` résszel.

Két módon kerül az autókra, ugyanazokkal az értékekkel:
- a `hp_cars/handling/` mappa **handling.meta fájljaiból** (ehhez kell a `handlingId` átírása, lásd 6. pont);
- a `hotpursuit` script **menet közben is ráhúzza** minden autóra, amit lerak.

Ha a `config.lua`-ban módosítasz, szólj, és a handling.meta fájlokat is újragenerálom, hogy egyezzenek.

**A legegyszerűbb:** kipróbálod a `/teszt` paranccsal, és megírod, mi a baj („a Supra túl csúszós”, „a Bolide túl lassan gyorsul”), én pedig átírom.

**Ha magad állítanád**, a legfontosabb értékek:

| Érték | Mit állít | Több = |
|---|---|---|
| `fInitialDriveForce` | Gyorsulás | gyorsabban gyorsul |
| `fInitialDriveMaxFlatVel` + `topSpeedKmh` | Végsebesség | gyorsabb |
| `fTractionCurveMax` / `Min` | Tapadás | jobban tapad, kevésbé csúszik |
| `fLowSpeedTractionLossMult` | Kipörgés induláskor | jobban kipörög |
| `fHandBrakeForce` | Kézifék (driftelés) | élesebben becsúszik |
| `fBrakeForce` | Fék | erősebben fékez |
| `fSteeringLock` | Kormányzás szöge | élesebben fordul |
| `fMass` | Súly | nehezebb, jobban lök |
| `fDriveBiasFront` | Hajtás: 0 = hátsó, 1 = első, 0,3–0,5 = összkerék | |

Módosítás után a txAdmin konzoljába írd be: `restart hotpursuit`, és a játékban `/teszt` paranccsal kérj új autót.

## 8. Gyakori gondok

- **„Couldn't load resource hotpursuit”** → a mappa nem a `resources` mappában van, vagy elírtad a nevét a `server.cfg`-ben.
- **A haverok nem tudnak csatlakozni** → ellenőrizd a portnyitást (TCP **és** UDP 30120) és a tűzfalat, vagy használjatok Radmin VPN-t.
- **Egy letöltött autó nem jelenik meg** (helyette a GTA-s jön) → rossz a spawn-név a `config.lua`-ban, vagy a fájlok nem a megfelelő mappában vannak. A szerver konzolja kiírja a hibákat.
- **Láthatatlan vagy hiányos autó** → hiányzik egy `.ytd` (textúra) fájl a `stream` mappából.
- Bármilyen hibánál másold be ide a szerver konzoljának vagy az F8-as konzolnak a hibaüzenetét, és kijavítom.
