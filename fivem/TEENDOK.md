# Hot Pursuit – feljegyzett teendők

## Utólag berakott autók modellje nem jön be (a GTA-s tartalék jelenik meg)
- Valószínű ok: a `.meta` fájlok a `stream` mappában vannak (vagy egy kész FiveM-es
  mappa került egyben a `stream`-be), és nem a `hp_cars\data\<autó>\` mappában.
- Ellenőrizni: `stream\<autó>\` → csak `.yft` / `.ytd`; `data\<autó>\` → `vehicles.meta` (+ carvariations, carcols).
- A pontos név a `vehicles.meta` `<modelName>` sora – egyezzen a config.lua-val.
- Ötlet: `/autoteszt` parancs, ami kiírja, melyik autó modellje van meg és melyiké nincs.
- Érintett: Nissan GT-R R35 (`r35`), Nissan Skyline R34 és a többi utólag hozzáadott.

## Függőben
- FFA újraéledési pontok pontosítása a Humane Labsben (`/ffapont`).
- Admin menü és FFA kipróbálása játékban.

## Event-ötletek (kiválasztva, később megcsinálni)
1. **Bújócska tárgyként (Prop Hunt):** a bújók tárgyakká (kuka, hordó, tűzcsap…) változnak és
   elbújnak egy környéken; a keresőknek 5 percük van. Ha a kereső rossz tárgyra lő, ő sebződik.
2. **GTA-s helykitalálás:** a szerver mutat egy képet a térkép egy véletlen pontjáról, mindenki
   odarohan, ahol szerinte van. Aki 2 perc alatt a legközelebb ér, pontot kap. 5 kör egy játék.
