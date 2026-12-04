-- parkour_map – szerver oldal (v3 – univerzalis parser)
-- Beolvassa a palyafajlokat (map.xml, map2.xml ... map10.xml) es tobbfele
-- XML formatumot is ismer: Menyoo Spooner, Map Editor, es ezek valtozatai
-- (gyerek-tag <X> VAGY attributum x="", kis- es nagybetu is).
-- A beparszolt propokat elkuldi a klienseknek, akik lerakjak oket lokalisan.

local function toF(s)
    if not s then return nil end
    s = s:gsub('%s+', ''):gsub(',', '.')
    return tonumber(s)
end

-- Egy koordinata-komponens kiszedese blokkbol: gyerek-tag VAGY attributum,
-- kis- es nagybetu is (X vagy x).
local function childval(block, letter)
    return block:match('<' .. letter:upper() .. '>(.-)</' .. letter:upper() .. '>')
        or block:match('<' .. letter:lower() .. '>(.-)</' .. letter:lower() .. '>')
end

local function attrval(s, letter)
    return s:match('[%s<]' .. letter:upper() .. '%s*=%s*"([^"]*)"')
        or s:match('[%s<]' .. letter:lower() .. '%s*=%s*"([^"]*)"')
end

-- X/Y/Z egy adott tag-bol (pl. 'Position', 'PositionRotation', 'Rotation').
-- Kezeli: <Tag><X>..</X>..</Tag>  ES  <Tag x=".." y=".." z=".."/> formakat is.
local function xyz(block, tag)
    local sub = block:match('<' .. tag .. '>(.-)</' .. tag .. '>')
    if sub then
        local x, y, z = toF(childval(sub, 'X')), toF(childval(sub, 'Y')), toF(childval(sub, 'Z'))
        if x and y and z then return x, y, z end
    end
    local a = block:match('<' .. tag .. '[^>]*/?>')
    if a then
        local x, y, z = toF(attrval(a, 'X')), toF(attrval(a, 'Y')), toF(attrval(a, 'Z'))
        if x and y and z then return x, y, z end
    end
    return nil
end

-- Modell-hash kiszedese egy blokkbol (nevbol vagy szam-hashbol).
local function hashOf(block)
    local name = block:match('<HashName>(.-)</HashName>')
    if name and name ~= '' then return GetHashKey(name) end
    local mh = block:match('<ModelHash>(.-)</ModelHash>')
        or block:match('<Hash>(.-)</Hash>')
        or block:match('<Model>(.-)</Model>')
    if mh then
        mh = mh:gsub('%s+', '')
        local n = tonumber(mh)
        if n then return math.tointeger(n) or n end
        if mh ~= '' then return GetHashKey(mh) end
    end
    return nil
end

-- Forgatas kiszedese: Menyoo (Pitch/Roll/Yaw) VAGY Rotation X/Y/Z.
local function rotOf(block)
    local pr = block:match('<PositionRotation>(.-)</PositionRotation>')
    if pr then
        local p = toF(pr:match('<Pitch>(.-)</Pitch>') or pr:match('<pitch>(.-)</pitch>'))
        local r = toF(pr:match('<Roll>(.-)</Roll>') or pr:match('<roll>(.-)</roll>'))
        local y = toF(pr:match('<Yaw>(.-)</Yaw>') or pr:match('<yaw>(.-)</yaw>'))
        if p or r or y then return p or 0.0, r or 0.0, y or 0.0 end
    end
    local rx, ry, rz = xyz(block, 'Rotation')
    if rx then return rx, ry, rz end
    return 0.0, 0.0, 0.0
end

-- Pozicio kiszedese tobb lehetseges tag-bol.
local function posOf(block)
    local x, y, z = xyz(block, 'PositionRotation')
    if x then return x, y, z end
    x, y, z = xyz(block, 'Position')
    if x then return x, y, z end
    x, y, z = xyz(block, 'Coords')
    if x then return x, y, z end
    x, y, z = xyz(block, 'Coordinates')
    if x then return x, y, z end
    return nil
end

-- Univerzalis parser: vegigmegy a lehetseges "objektum" burkolo tageken,
-- es amelyikkel talal propokat, azt hasznalja.
local function parseAny(xml)
    -- teleport kiindulopont (Menyoo-nal van ReferenceCoords)
    local tele
    local rx, ry, rz = xml:match('<ReferenceCoords>.-<X>(.-)</X>.-<Y>(.-)</Y>.-<Z>(.-)</Z>')
    if rx then tele = { x = toF(rx) or 0.0, y = toF(ry) or 0.0, z = toF(rz) or 0.0 } end

    local wrappers = { 'Placement', 'MapObject', 'Object', 'Prop', 'Entity', 'Item' }
    for _, w in ipairs(wrappers) do
        local props = {}
        for block in xml:gmatch('<' .. w .. '[%s>](.-)</' .. w .. '>') do
            local hash = hashOf(block)
            if hash then
                local x, y, z = posOf(block)
                if x then
                    local p, r, yw = rotOf(block)
                    props[#props + 1] = { h = hash, x = x, y = y, z = z, p = p, r = r, w = yw }
                    if not tele then tele = { x = x, y = y, z = z } end
                end
            end
        end
        if #props > 0 then
            return props, tele, w
        end
    end
    return {}, tele, nil
end

local MAPS = {}
local READY = false

CreateThread(function()
    local names = {
        'map.xml', 'map2.xml', 'map3.xml', 'map4.xml', 'map5.xml',
        'map6.xml', 'map7.xml', 'map8.xml', 'map9.xml', 'map10.xml',
    }
    for _, n in ipairs(names) do
        local xml = LoadResourceFile(GetCurrentResourceName(), n)
        if xml and xml ~= '' then
            print(('[parkour_map] %s: %d byte beolvasva.'):format(n, #xml))
            local props, tele, w = parseAny(xml)
            if #props > 0 then
                MAPS[#MAPS + 1] = { file = n, coords = tele, props = props }
                print(('[parkour_map]   -> %d prop (<%s> blokkok).'):format(#props, w))
            else
                print(('[parkour_map]   -> 0 prop! Ismeretlen formatum. Elso 300 karakter:'))
                print('[parkour_map]   ' .. (xml:sub(1, 300):gsub('[\r\n]', ' ')))
            end
        end
    end
    READY = true
    print(('[parkour_map] Kesz: %d palya betoltve a szerveren.'):format(#MAPS))
end)

local function sendTo(target)
    local meta = {}
    for i, m in ipairs(MAPS) do
        meta[i] = { file = m.file, coords = m.coords, count = #m.props }
    end
    TriggerClientEvent('parkour_map:meta', target, meta)
    -- propok darabokban (max 150 / event), hogy a nagy palyak ne vesszenek el
    for i, m in ipairs(MAPS) do
        local chunk = {}
        for _, pp in ipairs(m.props) do
            chunk[#chunk + 1] = pp
            if #chunk >= 150 then
                TriggerClientEvent('parkour_map:props', target, i, chunk)
                chunk = {}
            end
        end
        if #chunk > 0 then
            TriggerClientEvent('parkour_map:props', target, i, chunk)
        end
    end
end

local sent = {}

RegisterNetEvent('parkour_map:request', function()
    local src = source
    if not READY then return end
    if sent[src] then return end
    sent[src] = true
    sendTo(src)
end)

AddEventHandler('playerDropped', function()
    sent[source] = nil
end)
