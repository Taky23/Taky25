fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hp_peds'
description 'Hot Pursuit – ped-skinek (replace pedek a stream/ mappában)'

-- A stream/ mappa automatikusan betöltődik → a vanilla pedek lecserélhetők
-- (pl. a_f_y_fitness_01). Ehhez NEM kell peds.meta.
--
-- FIGYELEM: az ADDON pedek (saját néven, pl. Cyberpunk_Girl) regisztrálása
-- a peds.meta-n keresztül a legtöbb szerveren CRASH-t okoz:
--   "PoseMatcherStore Pool Full, Size == 28"
-- mert a GTA pose-matcher pool-ja megtelik. Ehhez külön pool-méret növelés
-- (gameconfig) kell + a ped tényleges modell-fájljai. Amíg ez nincs meg, az
-- addon-ped betöltés ki van kapcsolva, hogy a szerver elinduljon.
--
-- Ha később addon pedet akarsz: tedd a modell-fájlokat a stream/<név>/ alá,
-- a beállítást a data/<név>/peds.meta-ba, told fel a pool-limitet, majd vedd
-- ki a komment-jelet az alábbi két blokkról:
--
-- files {
--     'data/**/*.meta',
-- }
-- data_file 'PED_METADATA_FILE' 'data/**/peds.meta'
