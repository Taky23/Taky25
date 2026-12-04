=== parkour_map - Menyoo stunt/parkour XML betolto (TOBB palya) ===

PALYAFAJLOK NEVE (a parkour_map mappaban):
  map.xml, map2.xml, map3.xml ... egeszen map10.xml-ig
  (annyit teszel be amennyit akarsz; a hianyzokat atugorja)

HASZNALAT:
  1) Tolts le Menyoo stunt/parkour mapeket (.xml Spooner mentesek).
  2) Nevezd el oket: map.xml, map2.xml, map3.xml ... es tedd ebbe a mappaba.
  3) server.cfg:  ensure parkour_map
  4) Inditsd ujra a szervert (vagy: refresh + ensure parkour_map).
  5) Jatekban:
       /parkourmap        -> 1. palya
       /parkourmap 2      -> 2. palya (stb.)
       /parkourmap lista  -> hany palya toltodott be
       /parkourmap ki     -> vissza oda ahol voltal

MEGJEGYZESEK:
  - A konzolban minden palyarol kiirja: [parkour_map] mapX.xml: N prop.
  - Ha ket palya UGYANOTT epult (azonos koordinatak), atfedhetnek egymast.
    Ha ez gond, szolj - el tudom tolni oket kulon helyekre.
  - Ha a propok ferden allnak: a client.lua SetEntityRotation ...,2,... szamat
    allitom at (0..5 kozott).
