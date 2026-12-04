fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'parkour_map'
author 'Taky25'
description 'Menyoo / Map Editor stunt-parkour XML betolto (szerver olvassa, kliens rakja le)'
version '2.1.0'

client_script 'client.lua'
server_script 'server.lua'

-- A LoadResourceFile csak a felsorolt fajlokat latja -> a palyafajlokat deklaralni kell.
files {
    'map*.xml',
}
