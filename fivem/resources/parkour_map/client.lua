-- Menyoo stunt/parkour XML betöltő – TÖBB pálya (kliens oldal, lokálisan rakja le a propokat)
-- Pályafájlok neve: map.xml, map2.xml, map3.xml ... map10.xml  (a parkour_map mappában)
-- Parancsok:
--   /parkourmap        -> teleport az 1. pályához
--   /parkourmap 2      -> teleport a 2. pályához (stb.)
--   /parkourmap lista  -> hány pálya töltődött be
--   /parkourmap ki     -> vissza oda, ahol eredetileg voltál

local spawned  = {}
local maps     = {}      -- { { file=, coords=vector3, count=n } }
local savedPos = nil

local function toF(s)
    if not s then return nil end
    s = s:gsub(',', '.')
    return tonumber(s)
end

local function loadOne(fname)
    local xml = LoadResourceFile(GetCurrentResourceName(), fname)
    if not xml or xml == '' then return nil end

    -- teleport-cél: elsőként a ReferenceCoords, ha nincs, az első prop helye
    local tele
    local rx, ry, rz = xml:match('<ReferenceCoords>.-<X>(.-)</X>.-<Y>(.-)</Y>.-<Z>(.-)</Z>')
    if rx then tele = vector3(toF(rx) or 0.0, toF(ry) or 0.0, toF(rz) or 0.0) end

    local placed, seen = 0, 0
    for block in xml:gmatch('<Placement>(.-)</Placement>') do
        seen = seen + 1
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

        local pr = block:match('<PositionRotation>(.-)</PositionRotation>')
        if hash and pr and isProp then
            local x = toF(pr:match('<X>(.-)</X>'))
            local y = toF(pr:match('<Y>(.-)</Y>'))
            local z = toF(pr:match('<Z>(.-)</Z>'))
            local pitch = toF(pr:match('<Pitch>(.-)</Pitch>')) or 0.0
            local roll  = toF(pr:match('<Roll>(.-)</Roll>')) or 0.0
            local yaw   = toF(pr:match('<Yaw>(.-)</Yaw>')) or 0.0
            if x and y and z and IsModelValid(hash) then
                RequestModel(hash)
                local t0 = GetGameTimer()
                while not HasModelLoaded(hash) and GetGameTimer() - t0 < 4000 do Wait(0) end
                if HasModelLoaded(hash) then
                    local obj = CreateObject(hash, x + 0.0, y + 0.0, z + 0.0, false, false, false)
                    SetEntityRotation(obj, pitch, roll, yaw, 2, true)
                    FreezeEntityPosition(obj, true)
                    SetEntityCollision(obj, true, true)
                    SetEntityLodDist(obj, 2500)
                    SetModelAsNoLongerNeeded(hash)
                    spawned[#spawned + 1] = obj
                    placed = placed + 1
                    if not tele then tele = vector3(x, y, z) end
                end
            end
        end
        if seen % 15 == 0 then Wait(0) end
    end

    maps[#maps + 1] = { file = fname, coords = tele, count = placed }
    print(('[parkour_map] %s: %d prop lerakva.'):format(fname, placed))
    return placed
end

CreateThread(function()
    Wait(2500)
    local names = {
        'map.xml', 'map2.xml', 'map3.xml', 'map4.xml', 'map5.xml',
        'map6.xml', 'map7.xml', 'map8.xml', 'map9.xml', 'map10.xml',
    }
    local total = 0
    for _, n in ipairs(names) do
        local c = loadOne(n)
        if c then total = total + c end
    end
    if #maps == 0 then
        print('[parkour_map] HIBA: egy pályafájlt sem találtam (map.xml, map2.xml, ...).')
    else
        print(('[parkour_map] Kesz: %d pálya, összesen %d prop.'):format(#maps, total))
    end
end)

local function notify(txt)
    TriggerEvent('chat:addMessage', { color = { 120, 200, 255 }, args = { 'Parkour map', txt } })
end

local function tpTo(coords)
    local ped = PlayerPedId()
    if not savedPos then savedPos = GetEntityCoords(ped) end
    DoScreenFadeOut(300); Wait(350)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    SetEntityCoords(ped, coords.x, coords.y, coords.z + 2.0, false, false, false, false)
    local t0 = GetGameTimer()
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() - t0 < 3000 do Wait(0) end
    Wait(150); DoScreenFadeIn(400)
end

RegisterCommand('parkourmap', function(_, args)
    local a1 = (args[1] or ''):lower()
    local ped = PlayerPedId()

    if a1 == 'ki' or a1 == 'vissza' then
        if savedPos then
            DoScreenFadeOut(300); Wait(350)
            SetEntityCoords(ped, savedPos.x, savedPos.y, savedPos.z, false, false, false, false)
            savedPos = nil
            Wait(200); DoScreenFadeIn(400)
        else
            notify('Nem voltál pályán.')
        end
        return
    end

    if a1 == 'lista' or a1 == 'list' then
        if #maps == 0 then notify('Nincs betöltött pálya.') return end
        notify(('%d pálya van. Válts: /parkourmap 1 .. %d'):format(#maps, #maps))
        for i, m in ipairs(maps) do
            notify(('  %d. %s (%d prop)'):format(i, m.file, m.count))
        end
        return
    end

    local idx = tonumber(a1) or 1
    local m = maps[idx]
    if not m then notify(('Nincs %d. pálya. /parkourmap lista'):format(idx)) return end
    if not m.coords then notify('Ennél a pályánál nincs koordináta (de a propok ott vannak).') return end
    tpTo(m.coords)
    notify(('%d. pálya (%s). Váltás: /parkourmap <szám> | Vissza: /parkourmap ki'):format(idx, m.file))
end, false)

TriggerEvent('chat:addSuggestion', '/parkourmap', 'Teleport parkour pályához', {
    { name = 'szám | lista | ki', help = 'üresen = 1. pálya' },
})

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        for _, o in ipairs(spawned) do if DoesEntityExist(o) then DeleteEntity(o) end end
        spawned = {}
    end
end)
