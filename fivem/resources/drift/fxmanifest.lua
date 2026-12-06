fx_version 'cerulean'
game 'gta5'

-- Drift rendszer – solo/haver drift autók + valós idejű pontozás
-- /drift            -> alap drift autó (ZR350)
-- /drift <név>      -> konkrét drift autó
-- /drift list       -> elérhető autók
-- Bekapcsolás: ensure drift

author 'Hot Pursuit'
description 'Drift autok + drift pontozo (solo)'
version '1.0.0'

client_scripts {
    'client/main.lua',
}
