fx_version 'cerulean'
game 'gta5'

-- BMW 1M (stance/drift) – addon autó
-- Használható modell: 1m   (a pack metái több nevet is felsorolnak, de csak az 1m-hez van modell)
-- Bekapcsolás a server.cfg-ben:  ensure 1mdrift

files {
    'data/handling.meta',
    'data/vehicles.meta',
    'data/carvariations.meta',
    'data/carcols.meta',
    'data/vehiclelayouts.meta',
}

data_file 'HANDLING_FILE'          'data/handling.meta'
data_file 'VEHICLE_METADATA_FILE'  'data/vehicles.meta'
data_file 'VEHICLE_VARIATION_FILE' 'data/carvariations.meta'
data_file 'CARCOLS_FILE'           'data/carcols.meta'
data_file 'VEHICLE_LAYOUTS_FILE'   'data/vehiclelayouts.meta'
