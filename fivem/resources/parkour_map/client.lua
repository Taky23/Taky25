-- Menyoo stunt/parkour XML betöltő (kliens oldal, lokálisan rakja le a propokat)
-- Használat: tedd a letöltött Menyoo mentést ebbe a mappába "map.xml" néven,
-- majd a server.cfg-ben: ensure parkour_map
-- Parancsok: /parkourmap  (teleport a pályához) | /parkourmap ki (visszateleport)

local spawned = {}
local refCoords = nil
local savedPos = nil

local function toF(s)
    if not s then return nil end
    s = s:gsub(',', '.')
    return tonumber(s)
end

local function loadMap()
    local xml = LoadResourceFile(GetCurrentResourceName(), 'map.xml')
    if not xml or xml == '' then
        print('[parkour_map] HIBA: nincs map.xml a parkour_map mappaban!')
        return
    end

    -- referencia-koordinata (ide teleportal a /parkourmap)
    local rx, ry, rz = xml:match('<ReferenceCoords>.-<X>(.-)</X>.-<Y>(.-)</Y>.-<Z>(.-)</Z>')
    if rx then refCoords = vector3(toF(rx) or 0.0, toF(ry) or 0.0, toF(rz) or 0.0) end

    local placed, seen = 0, 0
    for block in xml:gmatch('<Placement>(.-)</Placement>') do
        seen = seen + 1
        -- modell: elobb nev (HashName), ha nincs akkor szamszeru hash (ModelHash)
        local hash
        local name = block:match('<HashName>(.-)</HashName>')
        if name and name ~= '' then
            hash = GetHashKey(name)
        else
            local mh = block:match('<ModelHash>(.-)</ModelHash>')
            if mh then hash = math.tointeger(tonumber(mh) or 0) end
        end

        -- csak targyak (Type 3). Ha nincs Type, akkor is probaljuk targykent.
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
                end
            end
        end
        if seen % 15 == 0 then Wait(0) end
    end
    print(('[parkour_map] Kesz: %d prop lerakva (%d placement a fajlban).'):format(placed, seen))
end

CreateThread(function()
    Wait(2500)
    loadMap()
end)

local function notify(txt)
    TriggerEvent('chat:addMessage', { color = { 120, 200, 255 }, args = { 'Parkour map', txt } })
end

RegisterCommand('parkourmap', function(_, args)
    local sub = (args[1] or ''):lower()
    local ped = PlayerPedId()
    if sub == 'ki' or sub == 'vissza' then
        if savedPos then
            DoScreenFadeOut(300); Wait(350)
            SetEntityCoords(ped, savedPos.x, savedPos.y, savedPos.z, false, false, false, false)
            savedPos = nil
            Wait(300); DoScreenFadeIn(400)
        else
            notify('Nem voltal a palyan.')
        end
        return
    end
    if not refCoords then notify('Nincs referencia-koordinata a map.xml-ben (teleport nelkul is ott van a palya).') return end
    savedPos = GetEntityCoords(ped)
    DoScreenFadeOut(300); Wait(350)
    RequestCollisionAtCoord(refCoords.x, refCoords.y, refCoords.z)
    SetEntityCoords(ped, refCoords.x, refCoords.y, refCoords.z + 2.0, false, false, false, false)
    local t0 = GetGameTimer()
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() - t0 < 3000 do Wait(0) end
    Wait(200); DoScreenFadeIn(400)
    notify('A pályánál vagy. Vissza: /parkourmap ki')
end, false)

TriggerEvent('chat:addSuggestion', '/parkourmap', 'Teleport a parkour pályához (vissza: /parkourmap ki)')

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        for _, o in ipairs(spawned) do if DoesEntityExist(o) then DeleteEntity(o) end end
        spawned = {}
    end
end)
