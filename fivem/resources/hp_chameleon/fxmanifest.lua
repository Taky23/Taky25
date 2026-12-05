fx_version 'cerulean'
game 'gta5'

name 'hp_chameleon'
author 'Taky25'
description 'Kaméleon festés asset-ek (vehicle_paint_ramps + gen9 meták) a tuning-telephez'
version '1.0.0'

-- FONTOS: a kaméleon-színekhez a szerveren GameBuild 2699 (vagy újabb) kell!
--   server.cfg:  sv_enforceGameBuild 2699

files {
    'data/carcols_gen9.meta',
    'data/carmodcols_gen9.meta',
    'data/carmodcols.ymt',
}

data_file 'CARCOLS_GEN9_FILE'               'data/carcols_gen9.meta'
data_file 'CARMODCOLS_GEN9_FILE'            'data/carmodcols_gen9.meta'
data_file 'FIVEM_LOVES_YOU_447B37BE29496FA0' 'data/carmodcols.ymt'
