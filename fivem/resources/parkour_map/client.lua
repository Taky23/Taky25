-- parkour_map – kliens oldal
-- A szervertől kéri a pályaadatokat, és lokálisan lerakja a propokat.
-- Parancsok:
--   /parkourmap        -> teleport az 1. pályához
--   /parkourmap 2      -> teleport a 2. pályához (stb.)
--   /parkourmap lista  -> hány pálya töltődött be
--   /parkourmap ki     -> vissza oda, ahol voltál

local spawned  = {}
local maps     = {}      -- meta: { {file=, coords=, count=} }
local savedPos = nil

CreateThread(function()
    Wait(1500)
    local tries = 0
    while #maps == 0 and tries < 20 do
        TriggerServerEvent('parkour_map:request')
        tries = tries + 1
        Wait(2500)
    end
    if #maps == 0 then
        print('[parkour_map] Nem jott valasz a szervertol (idotullepes vagy 0 palya).')
    end
end)

RegisterNetEvent('parkour_map:meta', function(meta)
    maps = meta or {}
    print(('[parkour_map] %d palya meta megerkezett.'):format(#maps))
end)

RegisterNetEvent('parkour_map:props', function(idx, props)
    CreateThread(function()
        local placed, seen = 0, 0
        for _, pp in ipairs(props) do
            seen = seen + 1
            local hash = pp.h
            if hash and IsModelValid(hash) then
                RequestModel(hash)
                local t0 = GetGameTimer()
                while not HasModelLoaded(hash) and GetGameTimer() - t0 < 4000 do Wait(0) end
                if HasModelLoaded(hash) then
                    local obj = CreateObject(hash, pp.x + 0.0, pp.y + 0.0, pp.z + 0.0, false, false, false)
                    SetEntityRotation(obj, (pp.p or 0.0) + 0.0, (pp.r or 0.0) + 0.0, (pp.w or 0.0) + 0.0, 2, true)
                    FreezeEntityPosition(obj, true)
                    SetEntityCollision(obj, true, true)
                    SetEntityLodDist(obj, 2500)
                    SetModelAsNoLongerNeeded(hash)
                    spawned[#spawned + 1] = obj
                    placed = placed + 1
                end
            end
            if seen % 15 == 0 then Wait(0) end
        end
        print(('[parkour_map] %d. palya: %d prop lerakva.'):format(idx, placed))
    end)
end)

local function notify(txt)
    TriggerEvent('chat:addMessage', { color = { 120, 200, 255 }, args = { 'Parkour map', txt } })
end

local function tpTo(c)
    local ped = PlayerPedId()
    if not savedPos then savedPos = GetEntityCoords(ped) end
    DoScreenFadeOut(300); Wait(350)
    RequestCollisionAtCoord(c.x, c.y, c.z)
    SetEntityCoords(ped, c.x + 0.0, c.y + 0.0, c.z + 2.0, false, false, false, false)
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
            notify(('  %d. %s (%d prop)'):format(i, m.file, m.count or 0))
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
