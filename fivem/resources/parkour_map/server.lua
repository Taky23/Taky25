-- parkour_map – szerver oldal
-- Beolvassa a pályafájlokat (map.xml, map2.xml ... map10.xml), kétféle formátumot ismer:
--   • Menyoo Spooner  (<Placement> + <PositionRotation>)
--   • Map Editor      (<MapObject> + <Position> + <Rotation>)
-- A beparszolt propokat elküldi a klienseknek, akik lerakják őket lokálisan.

local function toF(s)
    if not s then return nil end
    s = s:gsub(',', '.')
    return tonumber(s)
end

-- X/Y/Z kinyerése egy blokkból: gyerek-tag (<Position><X>..) VAGY attribútum (<Position X=".."/>) stílus
local function xyz(block, tag)
    local sub = block:match('<' .. tag .. '>(.-)</' .. tag .. '>')
    if sub then
        local x = toF(sub:match('<X>(.-)</X>'))
        local y = toF(sub:match('<Y>(.-)</Y>'))
        local z = toF(sub:match('<Z>(.-)</Z>'))
        if x and y and z then return x, y, z end
    end
    local a = block:match('<' .. tag .. '[^>]->')
    if a then
        local x = toF(a:match('X="([^"]*)"'))
        local y = toF(a:match('Y="([^"]*)"'))
        local z = toF(a:match('Z="([^"]*)"'))
        if x and y and z then return x, y, z end
    end
    return nil
end

-- Menyoo Spooner formátum
local function parseMenyoo(xml)
    local props, tele = {}, nil
    local rx, ry, rz = xml:match('<ReferenceCoords>.-<X>(.-)</X>.-<Y>(.-)</Y>.-<Z>(.-)</Z>')
    if rx then tele = { x = toF(rx) or 0.0, y = toF(ry) or 0.0, z = toF(rz) or 0.0 } end
    for block in xml:gmatch('<Placement>(.-)</Placement>') do
        local hash
        local name = block:match('<HashName>(.-)</HashName>')
        if name and name ~= '' then
            hash = GetHashKey(name)
        else
            local mh = block:match('<ModelHash>(.-)</ModelHash>')
            if mh then hash = math.tointeger(tonumber(mh) or 0) end
        end
        local ptype = block:match('<Type>(.-)</Type>')
        local isProp = (not ptype) or ptype == '3' or ptype == ''
        if hash and isProp then
            local x, y, z = xyz(block, 'PositionRotation')
            if x then
                local pr = block:match('<PositionRotation>(.-)</PositionRotation>') or ''
                props[#props + 1] = {
                    h = hash, x = x, y = y, z = z,
                    p = toF(pr:match('<Pitch>(.-)</Pitch>')) or 0.0,
                    r = toF(pr:match('<Roll>(.-)</Roll>')) or 0.0,
                    w = toF(pr:match('<Yaw>(.-)</Yaw>')) or 0.0,
                }
                if not tele then tele = { x = x, y = y, z = z } end
            end
        end
    end
    return props, tele
end

-- Map Editor formátum
local function parseMapEditor(xml)
    local props, tele = {}, nil
    for block in xml:gmatch('<MapObject>(.-)</MapObject>') do
        local ptype = block:match('<Type>(.-)</Type>')
        local isProp = (not ptype) or ptype == 'Prop' or ptype == ''
        local mh = block:match('<Hash>(.-)</Hash>') or block:match('<ModelHash>(.-)</ModelHash>')
        local hash = mh and math.tointeger(tonumber(mh) or 0)
        if hash and isProp then
            local x, y, z = xyz(block, 'Position')
            if x then
                local rp, rr, rw = xyz(block, 'Rotation')
                props[#props + 1] = {
                    h = hash, x = x, y = y, z = z,
                    p = rp or 0.0, r = rr or 0.0, w = rw or 0.0,
                }
                if not tele then tele = { x = x, y = y, z = z } end
            end
        end
    end
    return props, tele
end

local function parseMap(fname)
    local xml = LoadResourceFile(GetCurrentResourceName(), fname)
    if not xml or xml == '' then return nil end
    local props, tele = parseMenyoo(xml)
    local fmt = 'menyoo'
    if #props == 0 then
        props, tele = parseMapEditor(xml)
        fmt = 'mapeditor'
    end
    return { file = fname, coords = tele, props = props, fmt = fmt }
end

local MAPS = {}

CreateThread(function()
    local names = {
        'map.xml', 'map2.xml', 'map3.xml', 'map4.xml', 'map5.xml',
        'map6.xml', 'map7.xml', 'map8.xml', 'map9.xml', 'map10.xml',
    }
    for _, n in ipairs(names) do
        local m = parseMap(n)
        if m then
            if #m.props > 0 then
                MAPS[#MAPS + 1] = m
                print(('[parkour_map] %s: %d prop beolvasva (%s).'):format(n, #m.props, m.fmt))
            else
                print(('[parkour_map] %s: 0 prop - ismeretlen formatum vagy ures/HTML fajl!'):format(n))
            end
        end
    end
    print(('[parkour_map] Kesz: %d palya betoltve a szerveren.'):format(#MAPS))
end)

RegisterNetEvent('parkour_map:request', function()
    local src = source
    local meta = {}
    for i, m in ipairs(MAPS) do
        meta[i] = { file = m.file, coords = m.coords, count = #m.props }
    end
    TriggerClientEvent('parkour_map:meta', src, meta)
    for i, m in ipairs(MAPS) do
        TriggerClientEvent('parkour_map:props', src, i, m.props)
    end
end)
