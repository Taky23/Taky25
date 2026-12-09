-- Hot Pursuit – kliens oldal: kezdés, autó, lebukás, HUD, térképjelzések

local role        = nil     -- 'racer' | 'cop' | nil
local inRound     = false
local busted      = false
local bustedAt    = 0
local bustProg    = 0.0
local goAt        = 0       -- GetGameTimer() ms: indulás
local releaseAt   = 0       -- rendőröknél későbbi indulás
local roundEndAt  = 0
local released    = false
local myVeh       = nil
local racers, cops = {}, {}
local outRacers   = {}
local nearBlips   = {}
local pingBlips   = {}
local endScreen   = nil
local pendingTest = nil
raceEndScreen     = nil

-- ───────────── segédfüggvények ─────────────

local function loadModel(m, timeoutMs)
    local hash = type(m) == 'string' and GetHashKey(m) or m
    RequestModel(hash)
    local t = GetGameTimer()
    local warned = false
    while not HasModelLoaded(hash) and GetGameTimer() - t < (timeoutMs or 30000) do
        RequestModel(hash)
        if not warned and GetGameTimer() - t > 2000 then
            warned = true
            Notify('Autó betöltése… (nagy modellnél pár másodperc)')
        end
        Wait(50)
    end
    return hash, HasModelLoaded(hash)
end

local function resolveModel(car)
    local h = GetHashKey(car.model)
    if IsModelInCdimage(h) and IsModelAVehicle(h) then return car.model, h end
    for _, m in ipairs(car.alt or {}) do
        local ah = GetHashKey(m)
        if IsModelInCdimage(ah) and IsModelAVehicle(ah) then return m, ah end
    end
    if car.fallback then
        local f = GetHashKey(car.fallback)
        if IsModelInCdimage(f) and IsModelAVehicle(f) then return car.fallback, f end
    end
    return 'sultan', GetHashKey('sultan')
end

local function carFor(r, idx)
    local list = r == 'cop' and Config.CopCars or Config.RacerCars
    return list[idx] or list[1]
end

-- Melyik listás autó ez a modell (a saját modellje vagy a tartaléka alapján)?
local function carByModel(r, hash)
    local list = r == 'cop' and Config.CopCars or Config.RacerCars
    for _, car in ipairs(list) do
        if GetHashKey(car.model) == hash or (car.fallback and GetHashKey(car.fallback) == hash) then return car end
        for _, m in ipairs(car.alt or {}) do
            if GetHashKey(m) == hash then return car end
        end
    end
    if r == 'racer' or Config.CopsCanUseRacerCars then
        for _, car in pairs(Config.ContainerCars or {}) do
            if GetHashKey(car.model) == hash then return car end
        end
    end
    return nil
end

local function deleteMyVeh()
    if myVeh and DoesEntityExist(myVeh) then
        SetEntityAsMissionEntity(myVeh, true, true)
        DeleteEntity(myVeh)
    end
    myVeh = nil
end

local function removeBlips(tbl)
    for k, b in pairs(tbl) do
        if DoesBlipExist(b) then RemoveBlip(b) end
        tbl[k] = nil
    end
end

local function nthNode(x, y, z, n)
    local ok, found, pos, heading = pcall(GetNthClosestVehicleNodeWithHeading, x, y, z, n, 1, 3.0, 0)
    if ok and found then return pos, heading end
    if n == 1 then
        local found2, pos2, heading2 = GetClosestVehicleNodeWithHeading(x, y, z, 1, 3.0, 0)
        if found2 then return pos2, heading2 end
    end
    return nil
end

-- A megadott pont közelében keres egy szabad útszakaszt.
local function findRoad(x, y, z)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)
    SetEntityCoordsNoOffset(ped, x, y, z + 1.0, false, false, false)
    local t = GetGameTimer()
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() - t < 6000 do
        RequestCollisionAtCoord(x, y, z)
        Wait(0)
    end
    Wait(600)
    for n = 1, 25 do
        local pos, heading = nthNode(x, y, z, n)
        if pos and not IsAnyVehicleNearPoint(pos.x, pos.y, pos.z, 4.0) then return pos, heading end
        Wait(0)
    end
    local ok, gz = GetGroundZFor_3dCoord(x, y, 1000.0, false)
    return vector3(x, y, ok and gz or z), 0.0
end

local function spawnCar(car, pos, heading, plate)
    local name, hash = resolveModel(car)
    local _, ok = loadModel(hash)
    if not ok and car.fallback and name ~= car.fallback then
        print(('[hotpursuit] A(z) %s modell nem töltődött be 30 mp alatt, tartalék: %s'):format(name, car.fallback))
        Notify(('%s nem töltődött be, helyette: %s'):format(car.label, car.fallback))
        name, hash = car.fallback, GetHashKey(car.fallback)
        _, ok = loadModel(hash)
    end
    if not ok then
        print(('[hotpursuit] Nem sikerült betölteni: %s'):format(name))
        Notify(('Nem sikerült betölteni: %s'):format(name))
        FreezeEntityPosition(PlayerPedId(), false)
        return nil
    end
    deleteMyVeh()
    local veh = CreateVehicle(hash, pos.x, pos.y, pos.z + 0.5, heading, true, false)
    SetModelAsNoLongerNeeded(hash)
    if veh == 0 then
        print(('[hotpursuit] CreateVehicle sikertelen: %s'):format(name))
        Notify('Az autót nem sikerült lerakni.')
        FreezeEntityPosition(PlayerPedId(), false)
        return nil
    end
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleOnGroundProperly(veh)
    SetVehicleNumberPlateText(veh, plate or 'HOTPURS')
    SetVehicleModKit(veh, 0)
    ToggleVehicleMod(veh, 18, true) -- turbó
    SetVehicleDirtLevel(veh, 0.0)
    ApplyHandling(veh, Config.HandlingFor(car))
    ApplyCosmetics(veh, HPTunes[tostring(hash)])
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, false)
    SetPedIntoVehicle(ped, veh, -1)
    SetVehicleEngineOn(veh, true, true, false)
    myVeh = veh
    return veh
end

function HP_SpawnCar(car, pos, heading, plate) return spawnCar(car, pos, heading, plate) end

local function setPedModel(model)
    local hash = loadModel(model)
    SetPlayerModel(PlayerId(), hash)
    SetModelAsNoLongerNeeded(hash)
    SetPedDefaultComponentVariation(PlayerPedId())
end

-- ───────────── karakter (fivem-appearance) ─────────────

local APPEARANCE = 'fivem-appearance'
local KVP_LOOK = 'hp_appearance'
local creatorOpen = false
local askedForCharacter = false

local function hasNew()
    return GetResourceState('hp_karakter') == 'started'
end

local function hasCreator()
    return hasNew() or GetResourceState(APPEARANCE) == 'started'
end

local function savedLook()
    local raw = GetResourceKvpString(KVP_LOOK)
    if not raw or raw == '' then return nil end
    local ok, data = pcall(json.decode, raw)
    if ok and type(data) == 'table' and data.model then return data end
    return nil
end

local function lookModel(default)
    if hasNew() then
        local ok, m = pcall(function() return exports.hp_karakter:getModel() end)
        if ok and m then return m end
    end
    local look = savedLook()
    if look and hasCreator() then return look.model end
    return default
end

-- A mentett karaktert ráteszi a játékosra; ha nincs, az alap modellt kapja.
local function applyLook(defaultModel)
    -- /ped-del választott ped (ha van) mindent felülír
    if HP_ApplyChosenPed and HP_ApplyChosenPed() then return true end
    if hasNew() then
        local ok, done = pcall(function() return exports.hp_karakter:applySaved() end)
        if ok and done then return true end
    end
    local look = savedLook()
    if look and hasCreator() then
        local ok = pcall(function() exports[APPEARANCE]:setPlayerAppearance(look) end)
        if ok then return true end
    end
    if defaultModel and GetEntityModel(PlayerPedId()) ~= GetHashKey(defaultModel) then
        setPedModel(defaultModel)
    end
    return false
end

local function openCreator()
    if creatorOpen then return end
    if not hasCreator() then
        Notify('A karakterkészítő nincs telepítve a szerveren (fivem-appearance).')
        return
    end
    if inRound then
        Notify('Kör közben nem lehet karaktert szerkeszteni.')
        return
    end
    if hasNew() then
        creatorOpen = true
        exports.hp_karakter:open(function(saved)
            creatorOpen = false
            Notify(saved and 'Karakter elmentve! Módosítás bármikor: /karakter' or 'Karakterkészítés megszakítva.')
        end)
        return
    end
    creatorOpen = true
    -- új karakternél a szerkeszthető (freemode) modellel indulunk
    if not savedLook() then
        pcall(function() exports[APPEARANCE]:setPlayerModel('mp_m_freemode_01') end)
        local ped = PlayerPedId()
        SetPedDefaultComponentVariation(ped)
        SetPedHeadBlendData(ped, 0, 0, 0, 0, 0, 0, 0.5, 0.5, 0.0, false)
    end
    local config = {
        ped = true, headBlend = true, faceFeatures = true, headOverlays = true,
        components = true, props = true, tattoos = true,
    }
    local ok = pcall(function()
        exports[APPEARANCE]:startPlayerCustomization(function(appearance)
            creatorOpen = false
            if appearance then
                SetResourceKvp(KVP_LOOK, json.encode(appearance))
                Notify('Karakter elmentve! Módosítás bármikor: /karakter')
            else
                applyLook(Config.LobbyPed)
                Notify('Karakterkészítés megszakítva.')
            end
        end, config)
    end)
    if not ok then
        creatorOpen = false
        Notify('Nem sikerült megnyitni a karakterkészítőt.')
    end
end

local function toLobby()
    deleteMyVeh()
    local L = Config.Lobby
    exports.spawnmanager:spawnPlayer({ x = L.x, y = L.y, z = L.z, heading = L.heading, model = lookModel(Config.LobbyPed) }, function()
        applyLook(Config.LobbyPed)
        local function hasAnyLook()
            if hasNew() then
                local ok, h = pcall(function() return exports.hp_karakter:hasLook() end)
                return ok and h
            end
            return savedLook() ~= nil
        end
        if not askedForCharacter and hasCreator() and not hasAnyLook() then
            askedForCharacter = true
            SetTimeout(2500, function()
                if not inRound and not hasAnyLook() then
                    Notify('Üdv! Készítsd el a karakteredet. Később: /karakter')
                    openCreator()
                end
            end)
        end
    end)
end

RegisterCommand('karakter', function() openCreator() end, false)

function HP_InRound() return inRound or HP_RaceActive() or (HP_FFAActive and HP_FFAActive()) or (HP_RCActive and HP_RCActive()) end

-- ───────────── garázs ─────────────

local function garageItems(list, title, spawnAt)
    local items = { { label = '— ' .. title .. ' —' } }
    for _, car in ipairs(list) do
        items[#items + 1] = {
            label = car.label,
            value = function()
                local _, h = resolveModel(car)
                return HPTunes[tostring(h)] and 'tuningolt' or 'gyári'
            end,
            select = function()
                MenuClose()
                if inRound then Notify('Kör közben nem lehet garázsból lehívni.') return end
                CreateThread(function()
                    local ped = PlayerPedId()
                    local pos, heading
                    if spawnAt then
                        pos = vector3(spawnAt.x, spawnAt.y, spawnAt.z - 0.4)
                        heading = spawnAt.heading
                        if IsAnyVehicleNearPoint(pos.x, pos.y, pos.z, 3.0) then
                            Notify('A kiállóhely foglalt, az autó melletted jelenik meg.')
                            pos, heading = GetOffsetFromEntityInWorldCoords(ped, 0.0, 4.0, 0.0), GetEntityHeading(ped)
                        end
                    else
                        pos, heading = GetOffsetFromEntityInWorldCoords(ped, 0.0, 4.0, 0.0), GetEntityHeading(ped)
                    end
                    local veh = spawnCar(car, pos, heading, 'GARAZS')
                    if veh then
                        if spawnAt then
                            -- a játékos ne üljön bele automatikusan: sétáljon oda
                            TaskLeaveVehicle(ped, veh, 16)
                            SetVehicleEngineOn(veh, false, true, true)
                            Notify(('Kiállítva: %s. Ott vár a parkolóban.'):format(car.label))
                        else
                            Notify(('Lehívva: %s.'):format(car.label))
                        end
                    end
                end)
            end,
        }
    end
    return items
end

function HP_OpenGarage(spawnAt)
    if inRound then Notify('Kör közben nem lehet a garázst használni.') return end
    local items = garageItems(Config.RacerCars, 'Versenyautók', spawnAt)
    local policeOnly = {}
    for _, car in ipairs(Config.CopCars) do if car.class == 'cop' then policeOnly[#policeOnly + 1] = car end end
    for _, it in ipairs(garageItems(policeOnly, 'Rendőrautók', spawnAt)) do items[#items + 1] = it end
    local mine = {}
    for key, car in pairs(Config.ContainerCars or {}) do
        if HP_Owned and HP_Owned[key] then mine[#mine + 1] = car end
    end
    table.sort(mine, function(a, b) return a.label < b.label end)
    if #mine > 0 then
        for _, it in ipairs(garageItems(mine, 'Saját konténeres autók', spawnAt)) do items[#items + 1] = it end
    end
    -- boltban vett OP autók (ugyanaz az owned-lista)
    local opMine = {}
    for key, car in pairs(Config.ShopCars or {}) do
        if HP_Owned and HP_Owned[key] then opMine[#opMine + 1] = car end
    end
    table.sort(opMine, function(a, b) return a.label < b.label end)
    if #opMine > 0 then
        for _, it in ipairs(garageItems(opMine, 'Boltban vett OP autók', spawnAt)) do items[#items + 1] = it end
    end
    MenuOpen('GARÁZS', items)
end

RegisterCommand('garazs', function() HP_OpenGarage(nil) end, false)

-- admin menü: mindenki a lobbiba (üldözés / verseny közben nem)
RegisterNetEvent('hp:adm:lobby', function()
    if HP_FFALeave then HP_FFALeave() end
    if HP_RCLeave then HP_RCLeave() end
    if not inRound and not HP_RaceActive() then toLobby() end
end)

-- ───────────── spawnolás ─────────────

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    exports.spawnmanager:setAutoSpawnCallback(function()
        if HP_FFARespawn and HP_FFARespawn() then return end
        if inRound and role == 'cop' then
            TriggerServerEvent('hp:copRespawn')
        else
            toLobby()
        end
    end)
    exports.spawnmanager:setAutoSpawn(true)
    exports.spawnmanager:forceRespawn()

    TriggerEvent('chat:addSuggestion', '/versenyzo', 'Versenyző csapat')
    TriggerEvent('chat:addSuggestion', '/rendor', 'Rendőr csapat')
    TriggerEvent('chat:addSuggestion', '/autok', 'Autólista')
    TriggerEvent('chat:addSuggestion', '/auto', 'Autó választása', { { name = 'szám', help = 'a /autok listából' } })
    TriggerEvent('chat:addSuggestion', '/teszt', 'Autó kipróbálása körön kívül', { { name = 'szám', help = 'a /autok listából' } })
    TriggerEvent('chat:addSuggestion', '/uldozes', 'Üldözés (kör) indítása')
    TriggerEvent('chat:addSuggestion', '/stop', 'Kör leállítása')
    TriggerEvent('chat:addSuggestion', '/pont', 'Pontok')
    TriggerEvent('chat:addSuggestion', '/hp', 'Súgó')
    TriggerEvent('chat:addSuggestion', '/karakter', 'Karakterkészítő')
    TriggerEvent('chat:addSuggestion', '/idojaras', 'Időjárás mindenkinél', { { name = 'típus', help = 'nap, tiszta, felhos, borus, kod, eso, vihar, ho' } })
    TriggerEvent('chat:addSuggestion', '/garazs', 'Garázs: autók lehívása a saját tuningoddal')
end)

RegisterNetEvent('hp:copRespawnAt', function(d)
    if not d or not inRound or role ~= 'cop' then
        toLobby()
        return
    end
    exports.spawnmanager:spawnPlayer({ x = d.x, y = d.y, z = d.z, heading = 0.0, model = lookModel(Config.CopPed) }, function()
        applyLook(Config.CopPed)
        CreateThread(function()
            local pos, heading = findRoad(d.x, d.y, d.z)
            local veh = spawnCar(carFor('cop', d.car), pos, heading, 'RENDOR')
            if veh then SetVehicleSiren(veh, true) end
            Notify('Újra a nyomukban vagy!')
        end)
    end)
end)

-- ───────────── kör eleje / vége ─────────────

-- A játékos jelenlegi autója (ha sofőrként ül benne, és a szerephez illik)
function currentOwnVeh(r)
    local ped = PlayerPedId()
    local v = GetVehiclePedIsIn(ped, false)
    if v == 0 or GetPedInVehicleSeat(v, -1) ~= ped or IsEntityDead(v) then return 0 end
    -- A opció: mindenki azzal az autóval indul, amiben ÉPP ül (rendőr is, bármilyen autó).
    -- (A korábbi rendőr-korlát – csak rendőrautó – kivéve.)
    return v
end

-- A játékost a megadott helyre teszi: a saját autójával, vagy egy újonnan lehívottal.
function placePlayer(r, carIdx, pos, heading, plate, ownVeh)
    if ownVeh and ownVeh ~= 0 and DoesEntityExist(ownVeh) then
        local ownCar = carByModel(r, GetEntityModel(ownVeh))
        NetworkRequestControlOfEntity(ownVeh)
        SetEntityAsMissionEntity(ownVeh, true, true)
        SetEntityCoords(ownVeh, pos.x, pos.y, pos.z + 0.5, false, false, false, false)
        SetEntityHeading(ownVeh, heading)
        SetVehicleOnGroundProperly(ownVeh)
        SetVehicleFixed(ownVeh)
        SetVehicleEngineHealth(ownVeh, 1000.0)
        SetVehicleBodyHealth(ownVeh, 1000.0)
        SetVehicleDirtLevel(ownVeh, 0.0)
        if ownCar then ApplyHandling(ownVeh, Config.HandlingFor(ownCar)) end
        local ped = PlayerPedId()
        FreezeEntityPosition(ped, false)
        SetPedIntoVehicle(ped, ownVeh, -1)
        SetVehicleEngineOn(ownVeh, true, true, false)
        if myVeh and myVeh ~= ownVeh then deleteMyVeh() end
        myVeh = ownVeh
        return ownVeh
    end
    return spawnCar(carFor(r, carIdx), pos, heading, plate)
end

RegisterNetEvent('hp:roundStart', function(d)
    if HP_FFALeave then HP_FFALeave() end
    if HP_RCLeave then HP_RCLeave() end
    role, racers, cops = d.role, d.racers or {}, d.cops or {}
    outRacers, busted, bustProg, endScreen, released = {}, false, 0.0, nil, false
    removeBlips(nearBlips)
    removeBlips(pingBlips)
    inRound = true
    local now = GetGameTimer()
    goAt = now + d.countdown * 1000
    releaseAt = goAt + d.release * 1000
    roundEndAt = goAt + d.duration * 1000

    CreateThread(function()
        local ownVeh = currentOwnVeh(role)
        DoScreenFadeOut(300)
        Wait(350)
        applyLook(role == 'cop' and Config.CopPed or Config.RacerPed)
        local pos, heading = findRoad(d.spawn.x, d.spawn.y, d.spawn.z)
        local veh = placePlayer(role, d.car, pos, heading, role == 'cop' and 'RENDOR' or 'HOTPURS', ownVeh)
        if veh then FreezeEntityPosition(veh, true) end
        SetGameplayCamRelativeHeading(0.0)
        DoScreenFadeIn(600)
        if role == 'cop' then
            Notify(('RENDŐR vagy. %d mp múlva indulhatsz. Kapd el a versenyzőket!'):format(d.countdown + d.release))
        else
            Notify('VERSENYZŐ vagy. Bírd ki 5 percig, és ne hagyd, hogy elkapjanak!')
        end
    end)
end)

RegisterNetEvent('hp:roundEnd', function(d)
    inRound = false
    removeBlips(nearBlips)
    removeBlips(pingBlips)
    endScreen = { data = d, untilT = GetGameTimer() + 12000 }
    if myVeh and DoesEntityExist(myVeh) then FreezeEntityPosition(myVeh, true) end
    SetTimeout(4000, function()
        if not inRound then
            role = nil
            toLobby()
        end
    end)
end)

RegisterNetEvent('hp:racerOut', function(id)
    outRacers[id] = true
    if nearBlips[id] and DoesBlipExist(nearBlips[id]) then RemoveBlip(nearBlips[id]) end
    nearBlips[id] = nil
end)

RegisterNetEvent('hp:ping', function(list)
    if not inRound or role ~= 'cop' then return end
    removeBlips(pingBlips)
    for i, p in ipairs(list) do
        local area = AddBlipForRadius(p.x, p.y, p.z, 120.0)
        SetBlipColour(area, 1)
        SetBlipAlpha(area, 110)
        local b = AddBlipForCoord(p.x, p.y, p.z)
        SetBlipSprite(b, 326)
        SetBlipColour(b, 1)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(HuFix('Versenyző: ' .. (p.name or '?')))
        EndTextCommandSetBlipName(b)
        pingBlips[#pingBlips + 1] = area
        pingBlips[#pingBlips + 1] = b
    end
    if #list > 0 then
        Notify('Versenyzők helye frissítve a térképen!')
        PlaySoundFrontend(-1, 'TIMER_STOP', 'HUD_MINI_GAME_SOUNDSET', true)
    end
    local mine = pingBlips
    SetTimeout(9000, function()
        if mine == pingBlips then removeBlips(pingBlips) end
    end)
end)

-- ───────────── /teszt ─────────────

RegisterCommand('teszt', function(_, args)
    pendingTest = tonumber(args[1]) or 1
    TriggerServerEvent('hp:whoami')
end, false)

RegisterNetEvent('hp:youare', function(team, playing)
    local idx = pendingTest
    pendingTest = nil
    if not idx then return end
    if inRound or playing then
        Notify('Kör közben nem lehet tesztelni.')
        return
    end
    local car = carFor(team, idx)
    CreateThread(function()
        local ped = PlayerPedId()
        local c = GetOffsetFromEntityInWorldCoords(ped, 0.0, 4.0, 0.0)
        local name = resolveModel(car)
        if name ~= car.model then
            Notify(('%s: a modell (%s) nincs a szerveren, helyette: %s.'):format(car.label, car.model, name))
        end
        local veh = spawnCar(car, c, GetEntityHeading(ped), 'TESZT')
        if veh and name == car.model then
            Notify(('Teszt: %s'):format(car.label))
        end
    end)
end)

-- ───────────── közeli jelzések (rendőr látja a versenyzőt és fordítva) ─────────────

CreateThread(function()
    while true do
        Wait(500)
        if inRound and role then
            local me = GetEntityCoords(PlayerPedId())
            local targets = role == 'cop' and racers or cops
            for _, id in ipairs(targets) do
                local show = false
                local pl = GetPlayerFromServerId(id)
                if pl ~= -1 and not outRacers[id] and id ~= GetPlayerServerId(PlayerId()) then
                    local ped = GetPlayerPed(pl)
                    if DoesEntityExist(ped) and #(GetEntityCoords(ped) - me) < Config.CopNearRange then
                        show = true
                        if not nearBlips[id] or not DoesBlipExist(nearBlips[id]) then
                            local b = AddBlipForEntity(ped)
                            SetBlipColour(b, role == 'cop' and 1 or 3)
                            SetBlipScale(b, 1.0)
                            if role == 'racer' then SetBlipSprite(b, 56) end
                            nearBlips[id] = b
                        end
                    end
                end
                if not show and nearBlips[id] then
                    if DoesBlipExist(nearBlips[id]) then RemoveBlip(nearBlips[id]) end
                    nearBlips[id] = nil
                end
            end
        end
    end
end)

-- ───────────── fő ciklus: HUD, indulás, lebukás ─────────────

CreateThread(function()
    SetMaxWantedLevel(0)
    for i = 1, 15 do EnableDispatchService(i, false) end
    SetCreateRandomCops(false)
    SetCreateRandomCopsNotOnScenarios(false)
    SetCreateRandomCopsOnScenarios(false)

    while true do
        Wait(0)
        local now = GetGameTimer()
        local pid = PlayerId()
        if GetPlayerWantedLevel(pid) > 0 then
            ClearPlayerWantedLevel(pid)
        end

        if inRound and role then
            local ped = PlayerPedId()
            local startAt = role == 'cop' and releaseAt or goAt

            -- indulás előtt áll az autó
            if myVeh and DoesEntityExist(myVeh) then
                if now < startAt then
                    FreezeEntityPosition(myVeh, true)
                elseif not released then
                    released = true
                    FreezeEntityPosition(myVeh, false)
                    if role == 'cop' then SetVehicleSiren(myVeh, true) end
                    PlaySoundFrontend(-1, 'GO', 'HUD_MINI_GAME_SOUNDSET', true)
                end
            end

            -- visszaszámlálás
            if now < goAt then
                DrawTxt(0.5, 0.35, 2.0, tostring(math.ceil((goAt - now) / 1000)), 255, 200, 0, 255, true, 7)
            elseif now < goAt + 1200 then
                DrawTxt(0.5, 0.35, 1.6, 'INDULJ!', 80, 255, 120, 255, true, 7)
            end
            if role == 'cop' and now >= goAt and now < releaseAt then
                DrawTxt(0.5, 0.42, 0.8, ('Indulás: %d mp'):format(math.ceil((releaseAt - now) / 1000)), 120, 180, 255, 255, true)
            end

            -- felső sáv
            local alive = 0
            for _, id in ipairs(racers) do if not outRacers[id] then alive = alive + 1 end end
            DrawTxt(0.5, 0.02, 0.7, FormatTime(roundEndAt - math.max(now, goAt)), 255, 255, 255, 255, true, 7)
            if role == 'cop' then
                DrawTxt(0.015, 0.02, 0.55, 'RENDŐR', 90, 160, 255, 255, false, 4)
            else
                DrawTxt(0.015, 0.02, 0.55, 'VERSENYZŐ', 255, 120, 60, 255, false, 4)
            end
            DrawTxt(0.015, 0.055, 0.42, ('Versenyzők szabadon: %d / %d'):format(alive, #racers), 255, 255, 255, 220, false, 4)

            -- lebukás figyelése (csak a versenyzőnél)
            if role == 'racer' and not busted and now >= goAt then
                local dt = GetFrameTime()
                local dead = IsEntityDead(ped)
                local wrecked = myVeh and DoesEntityExist(myVeh)
                    and (IsEntityDead(myVeh) or GetVehicleEngineHealth(myVeh) <= 0.0)
                if dead or wrecked then
                    busted, bustedAt = true, now
                    TriggerServerEvent('hp:busted', nil, 'wrecked')
                else
                    local me = GetEntityCoords(ped)
                    local speed = IsPedInAnyVehicle(ped, false) and GetEntitySpeed(GetVehiclePedIsIn(ped, false)) or GetEntitySpeed(ped)
                    local nearest, nearestId = 9999.0, nil
                    for _, id in ipairs(cops) do
                        local pl = GetPlayerFromServerId(id)
                        if pl ~= -1 then
                            local cped = GetPlayerPed(pl)
                            if DoesEntityExist(cped) and not IsEntityDead(cped) then
                                local d = #(GetEntityCoords(cped) - me)
                                if d < nearest then nearest, nearestId = d, id end
                            end
                        end
                    end
                    if nearest < Config.BustRadius and speed < Config.BustSpeed then
                        bustProg = bustProg + dt / Config.BustSeconds
                    else
                        bustProg = math.max(0.0, bustProg - dt * 0.6)
                    end
                    if bustProg > 0.0 then
                        DrawTxt(0.5, 0.80, 0.6, 'MENEKÜLJ! A rendőr elkap!', 255, 60, 60, 255, true, 4)
                        DrawBar(0.5, 0.845, 0.22, 0.018, bustProg, 255, 50, 50)
                    end
                    if bustProg >= 1.0 then
                        busted, bustedAt = true, now
                        TriggerServerEvent('hp:busted', nearestId, 'bust')
                        PlaySoundFrontend(-1, 'LOSER', 'HUD_AWARDS', true)
                    end
                end
            end

            if busted then
                DrawTxt(0.5, 0.38, 2.2, 'BUSTED', 255, 40, 40, 255, true, 7)
                if now - bustedAt > 4000 then
                    inRound = false
                    role = nil
                    if not IsEntityDead(ped) then toLobby() end
                end
            end
        end

        -- kör végi eredmény
        if endScreen and now < endScreen.untilT then
            local d = endScreen.data
            local title, r, g, b = 'A KÖR VÉGET ÉRT', 255, 255, 255
            if d.winner == 'racers' then title, r, g, b = 'A VERSENYZŐK NYERTEK!', 255, 140, 60
            elseif d.winner == 'cops' then title, r, g, b = 'A RENDŐRÖK NYERTEK!', 90, 160, 255 end
            DrawRect(0.5, 0.42, 0.42, 0.42, 0, 0, 0, 170)
            DrawTxt(0.5, 0.24, 0.9, title, r, g, b, 255, true, 7)
            for i, row in ipairs(d.board or {}) do
                if i > 8 then break end
                DrawTxt(0.5, 0.31 + i * 0.035, 0.45,
                    ('%d. %s – %d pont   (elkapás: %d, megúszás: %d)'):format(i, row.name, row.points, row.busts, row.escapes),
                    255, 255, 255, 255, true, 4)
            end
        elseif endScreen then
            endScreen = nil
        end
    end
end)

-- ───────────── rádió tiltása és km/h kijelző ─────────────

CreateThread(function()
    local lastVeh = 0
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 then
            if Config.DisableRadio then
                if veh ~= lastVeh then
                    SetVehicleRadioEnabled(veh, false)
                    SetVehRadioStation(veh, 'OFF')
                    lastVeh = veh
                end
                SetUserRadioControlEnabled(false)
                DisableControlAction(0, 81, true)  -- következő rádióállomás
                DisableControlAction(0, 82, true)  -- előző rádióállomás
                DisableControlAction(0, 85, true)  -- rádiókerék
                if GetPlayerRadioStationIndex() ~= 255 then SetVehRadioStation(veh, 'OFF') end
            end
            if DoesVehicleHaveWeapons(veh) then
                for _, ctl in ipairs({ 68, 69, 70, 91, 92, 114, 331 }) do DisableControlAction(0, ctl, true) end
            end
            if Config.Speedometer then
                local kmh = math.floor(GetEntitySpeed(veh) * 3.6 + 0.5)
                DrawRect(0.925, 0.885, 0.105, 0.085, 0, 0, 0, 140)
                DrawTxt(0.925, 0.845, 0.95, tostring(kmh), 255, 255, 255, 255, true, 7)
                DrawTxt(0.925, 0.902, 0.38, 'km/h', 200, 200, 200, 255, true, 4)
            end
            Wait(0)
        else
            lastVeh = 0
            Wait(250)
        end
    end
end)

-- ───────────── NPC-k (gyalogosok, forgalom) kikapcsolása ─────────────

-- az admin menüből futás közben is ki-be kapcsolható (Config.NoNPCs)
local npcApplied = nil
CreateThread(function()
    while true do
        local off = Config.NoNPCs and true or false
        if off ~= npcApplied then
            npcApplied = off
            SetGarbageTrucks(not off)
            SetRandomBoats(not off)
            SetRandomTrains(not off)
            for i = 1, 15 do EnableDispatchService(i, not off) end
        end
        if off then
            SetPedDensityMultiplierThisFrame(0.0)
            SetScenarioPedDensityMultiplierThisFrame(0.0, 0.0)
            SetVehicleDensityMultiplierThisFrame(0.0)
            SetRandomVehicleDensityMultiplierThisFrame(0.0)
            if Config.NoParkedCars then SetParkedVehicleDensityMultiplierThisFrame(0.0) end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

-- a már kint lévő NPC-k eltakarítása a játékos körül
CreateThread(function()
    while true do
        while not Config.NoNPCs do Wait(1000) end
        for _, p in ipairs(GetGamePool('CPed')) do
            if not IsPedAPlayer(p) and not (HP_ProtectedPeds and HP_ProtectedPeds[p])
                and not IsPedInAnyVehicle(p, false) and NetworkHasControlOfEntity(p) then
                SetEntityAsMissionEntity(p, true, true)
                DeleteEntity(p)
            end
        end
        for _, veh in ipairs(GetGamePool('CVehicle')) do
            local driver = GetPedInVehicleSeat(veh, -1)
            if driver ~= 0 and not IsPedAPlayer(driver) and NetworkHasControlOfEntity(veh) then
                SetEntityAsMissionEntity(veh, true, true)
                DeleteEntity(driver)
                DeleteEntity(veh)
            end
        end
        Wait(2000)
    end
end)

-- ───────────── időjárás rögzítése ─────────────

local weather = Config.Weather or 'EXTRASUNNY'

RegisterNetEvent('hp:weather:set', function(w)
    weather = w
    ClearOverrideWeather()
    ClearWeatherTypePersist()
    SetWeatherTypeOvertimePersist(w, 10.0)
end)

CreateThread(function()
    TriggerServerEvent('hp:weather:get')
    while true do
        SetWeatherTypeNowPersist(weather)
        SetWeatherTypePersist(weather)
        SetOverrideWeather(weather)
        if weather ~= 'XMAS' then
            SetForceVehicleTrails(false)
            SetForcePedFootstepsTracks(false)
        end
        Wait(5000)
    end
end)

-- ───────────── pályaépítés ─────────────

local rec = nil
local recBlips = {}

local function clearRecBlips()
    for _, b in ipairs(recBlips) do if DoesBlipExist(b) then RemoveBlip(b) end end
    recBlips = {}
end

RegisterCommand('palya', function(_, args)
    local sub = (args[1] or ''):lower()
    if sub == 'uj' then
        local name = args[2]
        if not name then Notify('Használat: /palya uj <név> (szóköz és ékezet nélkül)') return end
        rec = { name = name, cps = {} }
        clearRecBlips()
        Notify(('Pályaépítés: %s. Állj a RAJTHOZ, és írd be: /palya cp'):format(name))
    elseif sub == 'cp' then
        if not rec then Notify('Előbb kezdj egy pályát: /palya uj <név>') return end
        local ped = PlayerPedId()
        local ent = GetVehiclePedIsIn(ped, false)
        if ent == 0 then ent = ped end
        local c = GetEntityCoords(ent)
        rec.cps[#rec.cps + 1] = { x = c.x, y = c.y, z = c.z }
        local b = AddBlipForCoord(c.x, c.y, c.z)
        ShowNumberOnBlip(b, #rec.cps)
        SetBlipColour(b, 5)
        recBlips[#recBlips + 1] = b
        Notify(#rec.cps == 1 and 'Rajt rögzítve. Menj a következő pontra: /palya cp'
            or ('%d. checkpoint rögzítve. Az utolsó lesz a CÉL. Mentés: /palya mentes'):format(#rec.cps))
    elseif sub == 'visszavon' then
        if not rec or #rec.cps == 0 then Notify('Nincs mit visszavonni.') return end
        rec.cps[#rec.cps] = nil
        local b = table.remove(recBlips)
        if b and DoesBlipExist(b) then RemoveBlip(b) end
        Notify(('Utolsó checkpoint törölve, maradt: %d'):format(#rec.cps))
    elseif sub == 'mentes' then
        if not rec or #rec.cps < 2 then Notify('Legalább 2 pont kell (rajt és cél).') return end
        TriggerServerEvent('hp:trackSave', rec.name, rec.cps)
        rec = nil
        clearRecBlips()
    elseif sub == 'megse' then
        rec = nil
        clearRecBlips()
        Notify('Pályaépítés megszakítva.')
    else
        Notify('/palya uj <név>, /palya cp, /palya visszavon, /palya mentes, /palya megse')
    end
end, false)

-- ───────────── verseny ─────────────

local race = nil
function HP_RaceActive() return race ~= nil end

local function fmtMs(ms)
    ms = math.max(0, math.floor(ms))
    return ('%d:%02d.%03d'):format(ms // 60000, (ms // 1000) % 60, ms % 1000)
end

local function setRaceBlip()
    if race.blip and DoesBlipExist(race.blip) then RemoveBlip(race.blip) end
    race.blip = nil
    local c = race.cps[race.idx]
    if not c then return end
    local b = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(b, race.idx == #race.cps and 38 or 1)
    SetBlipColour(b, 5)
    SetBlipRoute(b, true)
    SetBlipRouteColour(b, 5)
    race.blip = b
end

RegisterNetEvent('hp:raceStart', function(d)
    if HP_FFALeave then HP_FFALeave() end
    if HP_RCLeave then HP_RCLeave() end
    if inRound then return end
    local cps = d.cps
    race = { name = d.name, cps = cps, idx = 2, finished = false,
             goAt = GetGameTimer() + d.countdown * 1000 + 1500, released = false }
    CreateThread(function()
        local ownVeh = currentOwnVeh('racer')
        DoScreenFadeOut(300)
        Wait(350)
        local a, b = cps[1], cps[2]
        local dx, dy = b.x - a.x, b.y - a.y
        local len = math.max(0.01, math.sqrt(dx * dx + dy * dy))
        local fx, fy = dx / len, dy / len
        local rx, ry = fy, -fx
        local slot = (d.slot or 1) - 1
        local back = 8.0 + math.floor(slot / 2) * 8.0
        local side = (slot % 2 == 0) and -3.0 or 3.0
        local pos = vector3(a.x - fx * back + rx * side, a.y - fy * back + ry * side, a.z)
        local heading = GetHeadingFromVector_2d(dx, dy)
        local ped = PlayerPedId()
        SetEntityCoordsNoOffset(ped, pos.x, pos.y, pos.z + 1.0, false, false, false)
        local t = GetGameTimer()
        while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() - t < 5000 do
            RequestCollisionAtCoord(pos.x, pos.y, pos.z)
            Wait(0)
        end
        local veh = placePlayer('racer', d.car, pos, heading, 'VERSENY', ownVeh)
        if veh then
            SetVehicleOnGroundProperly(veh)
            FreezeEntityPosition(veh, true)
        end
        if race then setRaceBlip() end
        DoScreenFadeIn(500)
        Notify(('VERSENY: %s – %d checkpoint. Kövesd a sárga útvonalat!'):format(d.name, #cps - 1))
    end)
end)

RegisterNetEvent('hp:raceEnd', function(d)
    if race and race.blip and DoesBlipExist(race.blip) then RemoveBlip(race.blip) end
    if race and myVeh and DoesEntityExist(myVeh) then FreezeEntityPosition(myVeh, false) end
    race = nil
    raceEndScreen = { data = d, untilT = GetGameTimer() + 10000 }
end)

RegisterCommand('kiszall', function()
    if not race then Notify('Nem versenyzel.') return end
    TriggerServerEvent('hp:raceQuit')
    if race.blip and DoesBlipExist(race.blip) then RemoveBlip(race.blip) end
    if myVeh and DoesEntityExist(myVeh) then FreezeEntityPosition(myVeh, false) end
    race = nil
    Notify('Kiszálltál a versenyből.')
end, false)

CreateThread(function()
    while true do
        local now = GetGameTimer()
        if race then
            Wait(0)
            local veh = myVeh
            if now < race.goAt then
                if veh and DoesEntityExist(veh) then FreezeEntityPosition(veh, true) end
                local left = math.ceil((race.goAt - now) / 1000)
                if left <= Config.RaceCountdown then
                    DrawTxt(0.5, 0.35, 2.0, tostring(left), 255, 200, 0, 255, true, 7)
                end
            else
                if not race.released then
                    race.released = true
                    if veh and DoesEntityExist(veh) then FreezeEntityPosition(veh, false) end
                    PlaySoundFrontend(-1, 'GO', 'HUD_MINI_GAME_SOUNDSET', true)
                end
                if now < race.goAt + 1200 then
                    DrawTxt(0.5, 0.35, 1.6, 'RAJT!', 80, 255, 120, 255, true, 7)
                end
                if not race.finished then
                    local c = race.cps[race.idx]
                    local isFinish = race.idx == #race.cps
                    DrawMarker(1, c.x, c.y, c.z - 2.0, 0, 0, 0, 0, 0, 0, Config.RaceCpRadius * 1.6, Config.RaceCpRadius * 1.6, 6.0,
                        isFinish and 255 or 255, isFinish and 255 or 200, isFinish and 255 or 0, 90, false, false, 2, false, nil, nil, false)
                    if isFinish then
                        DrawMarker(4, c.x, c.y, c.z + 4.0, 0, 0, 0, 0, 0, 0, 4.0, 4.0, 4.0, 255, 255, 255, 220, false, true, 2, false, nil, nil, false)
                    end
                    local p = GetEntityCoords(PlayerPedId())
                    if #(p - vector3(c.x, c.y, c.z)) < Config.RaceCpRadius then
                        if isFinish then
                            race.finished = true
                            local ms = now - race.goAt
                            TriggerServerEvent('hp:raceFinish', ms)
                            PlaySoundFrontend(-1, 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET', true)
                            Notify(('CÉL! Időd: %s'):format(fmtMs(ms)))
                            if race.blip and DoesBlipExist(race.blip) then RemoveBlip(race.blip) end
                        else
                            race.idx = race.idx + 1
                            PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
                            setRaceBlip()
                        end
                    end
                end
                DrawTxt(0.5, 0.02, 0.7, fmtMs(now - race.goAt), 255, 255, 255, 255, true, 7)
                DrawTxt(0.015, 0.02, 0.55, 'VERSENY: ' .. race.name, 255, 200, 0, 255, false, 4)
                DrawTxt(0.015, 0.055, 0.42, race.finished and 'Célba értél – várd meg a többieket (kilépés: /kiszall)'
                    or ('Checkpoint: %d / %d'):format(race.idx - 1, #race.cps - 1), 255, 255, 255, 220, false, 4)
            end
        elseif raceEndScreen then
            Wait(0)
            if now > raceEndScreen.untilT then
                raceEndScreen = nil
            else
                local d = raceEndScreen.data
                DrawRect(0.5, 0.42, 0.42, 0.42, 0, 0, 0, 170)
                DrawTxt(0.5, 0.24, 0.9, 'VERSENY VÉGE – ' .. (d.name or ''), 255, 200, 0, 255, true, 7)
                if #(d.results or {}) == 0 then
                    DrawTxt(0.5, 0.36, 0.5, 'Senki nem ért célba.', 255, 255, 255, 255, true, 4)
                end
                for i, row in ipairs(d.results or {}) do
                    if i > 8 then break end
                    DrawTxt(0.5, 0.31 + i * 0.035, 0.5, ('%d. %s – %s'):format(i, row.name, row.time), 255, 255, 255, 255, true, 4)
                end
            end
        else
            Wait(250)
        end
    end
end)

-- ───────────── zene kikapcsolása az épületekben és a világban ─────────────

local STATIC_EMITTERS = {
    'LOS_SANTOS_VANILLA_UNICORN_01_STAGE', 'LOS_SANTOS_VANILLA_UNICORN_02_MAIN_ROOM',
    'LOS_SANTOS_VANILLA_UNICORN_03_BACK_ROOM', 'LOS_SANTOS_AMMUNATION_GUN_RANGE',
    'SE_LS_DOCKS_RADIO_01', 'SE_LS_DOCKS_RADIO_02', 'SE_LS_DOCKS_RADIO_03', 'SE_LS_DOCKS_RADIO_04',
    'SE_LS_DOCKS_RADIO_05', 'SE_LS_DOCKS_RADIO_06', 'SE_LS_DOCKS_RADIO_07', 'SE_LS_DOCKS_RADIO_08',
    'SE_DLC_APT_YACHT_BAR', 'SE_DLC_APT_YACHT_BEDROOM', 'SE_DLC_APT_YACHT_BRIDGE',
    'SE_DLC_BIKER_TEQUILALA', 'SE_DLC_BIKER_TEQUILALA_STAGE',
    'SE_MP_AP_RAD_v_apart_midspaz_lounge', 'SE_ba_dlc_club_exterior', 'SE_ba_dlc_int_01_Bogs',
    'SE_ba_dlc_int_01_Entry_Hall', 'SE_ba_dlc_int_01_Entry_Stairs', 'SE_ba_dlc_int_01_main_area',
    'SE_ba_dlc_int_01_main_area_2', 'SE_ba_dlc_int_01_office', 'SE_ba_dlc_int_01_rear_L_corridor',
    'COUNTRYSIDE_ALTRUIST_CULT_01', 'DLC_IE_Office_Garage_Radio_01',
}

CreateThread(function()
    if not Config.DisableWorldMusic then return end
    SetAudioFlag('DisableFlightMusic', true)
    SetAudioFlag('PoliceScannerDisabled', true)
    SetAudioFlag('WantedMusicDisabled', true)
    for _, e in ipairs(STATIC_EMITTERS) do SetStaticEmitterEnabled(e, false) end
    while true do
        -- a játékban elhelyezett rádiók (boltok, bárok, lakások) némítása
        if not IsAudioSceneActive('MP_POSITIONED_RADIO_MUTE_SCENE') then
            StartAudioScene('MP_POSITIONED_RADIO_MUTE_SCENE')
        end
        for _, e in ipairs(STATIC_EMITTERS) do SetStaticEmitterEnabled(e, false) end
        Wait(5000)
    end
end)
