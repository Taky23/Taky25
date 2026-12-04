fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'parkour_map'
author 'Taky25'
description 'Menyoo stunt/parkour XML betolto - a map.xml-bol lerakja a propokat'
version '1.0.0'

client_script 'client.lua'

-- A palyafajlokat le kell toltenie a kliensnek, kulonben a LoadResourceFile ures.
-- A map*.xml glob az osszes map.xml, map2.xml ... map10.xml-t befogja.
files {
    'map*.xml',
}
