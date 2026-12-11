fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'hotpursuit'
author 'Taky25'
description 'Hot Pursuit: versenyzők vs. rendőrök, 5 perces körök a teljes térképen'
version '1.0.0'

ui_page 'html/tuning.html'

files {
    'html/tuning.html',
    'html/sounds/*',
    'html/lockpick/*',
}

shared_scripts {
    'config.lua',
}

client_scripts {
    'client/hud.lua',
    'client/handling.lua',
    'client/tuning.lua',
    'client/main.lua',
    'client/commands.lua',
    'client/garage.lua',
    'client/extras.lua',
    'client/containers.lua',
    'client/ids.lua',
    'client/antilag.lua',
    'client/sounds.lua',
    'client/stabilizer.lua',
    'client/peds.lua',
    'client/nohelmet.lua',
    'client/menu.lua',
    'client/ffa.lua',
    'client/admin.lua',
    'client/rcrace.lua',
    'client/loot.lua',
    'client/arsenal.lua',
    'client/heist.lua',
}

server_scripts {
    'server/main.lua',
    'server/extras.lua',
    'server/containers.lua',
    'server/ffa.lua',
    'server/admin.lua',
    'server/rc_results.lua',
    'server/loot.lua',
    'server/arsenal.lua',
    'server/heist.lua',
}

dependencies {
    'spawnmanager',
    'chat',
}
