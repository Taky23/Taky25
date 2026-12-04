=== parkour_map v2 - Menyoo / Map Editor XML betolto (TOBB palya) ===

MIT TUD:
  - A SZERVER olvassa be a palyafajlokat (mindig mukodik, nincs kliens-cache gond).
  - Ket formatumot ismer: Menyoo Spooner ES Map Editor.
  - A propokat elkuldi a klienseknek, akik lokalisan lerakjak (nulla FPS-veszteseg masoknak).

PALYAFAJLOK (a parkour_map mappaban):
  map.xml, map2.xml, map3.xml ... map10.xml

HASZNALAT:
  1) Tedd be a palyafajlokat a fenti nevekkel.
  2) server.cfg:  ensure parkour_map
  3) Szerver RESTART (vagy: refresh + ensure parkour_map), majd LEPJ UJRA FEL.
  4) Jatekban:
       /parkourmap        -> 1. palya
       /parkourmap 2      -> 2. palya (stb.)
       /parkourmap lista  -> hany palya van
       /parkourmap ki     -> vissza

DIAGNOSZTIKA:
  A SZERVER konzoljaban megjelenik:
     [parkour_map] map.xml: 340 prop beolvasva (menyoo).
     [parkour_map] map3.xml: 0 prop - ismeretlen formatum vagy ures/HTML fajl!
     [parkour_map] Kesz: 6 palya betoltve a szerveren.
  Ha egy fajl "0 prop", az rossz formatumu (vagy HTML lett letoltve helyette).

HA A PROPOK FERDEN allnak:
  A client.lua SetEntityRotation ...,2,... szamat allitom at (0..5 kozott).
