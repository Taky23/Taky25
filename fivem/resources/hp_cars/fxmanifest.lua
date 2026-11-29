fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hp_cars'
description 'Hot Pursuit – hozzáadott autók (modellek a stream/, beállítások a data/ mappában)'

files {
    'data/**/*.meta',
    'handling/*.meta',
}

-- Hot Pursuit saját handling (HP_... nevek + a GTA-s tartalék- és rendőrautók felülírása)
data_file 'HANDLING_FILE'            'handling/*.meta'

data_file 'HANDLING_FILE'            'data/**/handling.meta'
data_file 'VEHICLE_METADATA_FILE'    'data/**/vehicles.meta'
data_file 'CARCOLS_FILE'             'data/**/carcols.meta'
data_file 'VEHICLE_VARIATION_FILE'   'data/**/carvariations.meta'
data_file 'VEHICLE_LAYOUTS_FILE'     'data/**/vehiclelayouts.meta'
