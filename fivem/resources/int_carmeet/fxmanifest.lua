fx_version 'cerulean'
game 'gta5'

-- LS Tuners Car Meet – föld alatti car meet / drift belső (MLO)
-- Igény: FiveM game build >= 2372 (nálad 2699, tartalmazza a Tuners DLC-t -> OK)
-- Bekapcsolás a server.cfg-ben:   ensure int_carmeet

this_is_a_map 'yes'

files {
    'stream/_manifest.ymf',
    'stream/tr_dlc_int_02_tr.ytyp',
}

-- Az interior-típus (ytyp) betöltése, hogy a belső geometria/entitások megjelenjenek
data_file 'DLC_ITYP_REQUEST' 'stream/tr_dlc_int_02_tr.ytyp'
