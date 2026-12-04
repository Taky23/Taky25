=== parkour_map - Menyoo stunt/parkour XML betolto ===

MIT CSINAL:
  Beolvassa a map.xml-t (egy Menyoo Spooner mentes), es lerakja az
  osszes propot a palya helyere. Mindenki latja, nulla netcode.

HASZNALAT:
  1) Tolts le egy Menyoo stunt/parkour mapet (pl. "Car Parkour Stunt [Menyoo]").
     A letoltott fajl egy .xml (Menyoo Spooner mentes).
  2) Nevezd at  map.xml -re, es tedd EBBE a mappaba (parkour_map/).
  3) A server.cfg-be:  ensure parkour_map
  4) Inditsd ujra a szervert (vagy: refresh + ensure parkour_map).
  5) Jatekban:  /parkourmap   -> teleport a palyahoz
                /parkourmap ki -> vissza oda ahol voltal

HA A PROPOK FERDEN allnak:
  A Menyoo forgatasi sorrend neha mas. Szolj, es a client.lua-ban a
  SetEntityRotation(...2...) utolso elotti szamat atallitom (0..5 kozott).

HA SEMMI nem jelenik meg:
  - Tenyleg "map.xml" a fajl neve es ebben a mappaban van?
  - A szerver konzoljaban mit ir a [parkour_map] sor? (hany prop)
