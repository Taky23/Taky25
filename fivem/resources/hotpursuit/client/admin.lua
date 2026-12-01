-- Admin menü – kliens oldal (F10 vagy /admin)
-- A felület a html/tuning.html-ben van; minden műveletet a szerver is ellenőriz (server/admin.lua).

local open = false
local noclip = false
local invisible = false
local god = false
local frozenByAdmin = false
local timeOverride = nil

local function nui(t, data)
    data = data or {}
    data.action = 'adm'
    data.type = t
    SendNUIMessage(data)
end

local function close()
    if not open then return end
    open = false
    SetNuiFocus(false, false)
    nui('close')
end

RegisterCommand('admin', function()
    if open then close() return end
    if HP_TuningOpen and HP_TuningOpen() then return end
    TriggerServerEvent('hp:adm:open')
end, false)
RegisterKeyMapping('admin', 'Admin menü', 'keyboard', 'F10')

RegisterNetEvent('hp:adm:denied', function() Notify('Ehhez nincs jogod.') end)

RegisterNetEvent('hp:adm:data', function(d, openIt)
    d.self = { noclip = noclip, invisible = invisible, god = god }
    d.me = GetPlayerServerId(PlayerId())
    local cars, seen = {}, {}
    local function add(c, group)
        if c.model and not seen[c.model] then seen[c.model] = true; cars[#cars + 1] = { model = c.model, label = c.label, group = group } end
    end
    for _, c in ipairs(Config.RacerCars or {}) do add(c, 'Versenyautók') end
    for _, c in ipairs(Config.CopCars or {}) do add(c, 'Rendőrautók') end
    d.cars = cars
    if openIt then
        open = true
        nui('open', { data = d })
        SetNuiFocus(true, true)
    elseif open then
        nui('data', { data = d })
    end
end)

RegisterNetEvent('hp:adm:toast', function(text, kind)
    if open then nui('toast', { text = text, kind = kind }) else Notify(text) end
end)

-- ── NUI visszahívások ──
RegisterNUICallback('admClose', function(_, cb) cb({}) close() end)
RegisterNUICallback('admRefresh', function(_, cb) cb({}) TriggerServerEvent('hp:adm:refresh') end)
RegisterNUICallback('admAct', function(d, cb) cb({}) TriggerServerEvent('hp:adm:act', d) end)

local function teleport(x, y, z, findGround)
    CreateThread(function()
        local ped = PlayerPedId()
        local ent = GetVehiclePedIsIn(ped, false)
        if ent == 0 or GetPedInVehicleSeat(ent, -1) ~= ped then ent = ped end
        DoScreenFadeOut(200)
        while not IsScreenFadedOut() do Wait(0) end
        FreezeEntityPosition(ent, true)
        if findGround then
            for h = 1000.0, -50.0, -50.0 do
                SetEntityCoordsNoOffset(ent, x, y, h, false, false, false)
                RequestCollisionAtCoord(x, y, h)
                Wait(30)
                local ok, gz = GetGroundZFor_3dCoord(x, y, h, false)
                if ok then z = gz + 1.0 break end
            end
        else
            RequestCollisionAtCoord(x, y, z)
        end
        SetEntityCoordsNoOffset(ent, x, y, z, false, false, false)
        local t = GetGameTimer()
        while not HasCollisionLoadedAroundEntity(ent) and GetGameTimer() - t < 3000 do Wait(0) end
        FreezeEntityPosition(ent, frozenByAdmin)
        DoScreenFadeIn(300)
    end)
end

local function heal()
    local ped = PlayerPedId()
    if IsEntityDead(ped) then
        local c = GetEntityCoords(ped)
        NetworkResurrectLocalPlayer(c.x, c.y, c.z, GetEntityHeading(ped), true, false)
        ped = PlayerPedId()
    end
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, 100)
    ClearPedBloodDamage(ped)
end

local function fix()
    local veh = GetVehiclePedIsIn(PlayerPedId(), true)
    if veh == 0 then return false end
    SetVehicleFixed(veh)
    SetVehicleDeformationFixed(veh)
    SetVehicleEngineHealth(veh, 1000.0)
    SetVehicleBodyHealth(veh, 1000.0)
    SetVehicleDirtLevel(veh, 0.0)
    return true
end

local function spawnCar(model)
    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then Notify('Nincs ilyen autó: ' .. model) return end
    CreateThread(function()
        RequestModel(hash)
        local t = GetGameTimer()
        while not HasModelLoaded(hash) and GetGameTimer() - t < 30000 do Wait(50) end
        if not HasModelLoaded(hash) then Notify('Az autó nem töltődött be.') return end
        local ped = PlayerPedId()
        local old = GetVehiclePedIsIn(ped, false)
        if old ~= 0 then SetEntityAsMissionEntity(old, true, true) DeleteEntity(old) end
        local p = GetEntityCoords(ped)
        local veh = CreateVehicle(hash, p.x, p.y, p.z + 0.5, GetEntityHeading(ped), true, false)
        SetModelAsNoLongerNeeded(hash)
        SetVehicleOnGroundProperly(veh)
        SetPedIntoVehicle(ped, veh, -1)
        if ApplyHandling and Config.HandlingFor then
            for _, c in ipairs(Config.RacerCars) do
                if GetHashKey(c.model) == hash then ApplyHandling(veh, Config.HandlingFor(c)) break end
            end
        end
        if ApplyCosmetics and HPTunes then ApplyCosmetics(veh, HPTunes[tostring(hash)]) end
        Notify('Autó: ' .. model)
    end)
end

-- a menü saját fülének műveletei (ezek csak a saját karakteredre hatnak)
RegisterNUICallback('admSelf', function(d, cb)
    cb({})
    local a = d.act
    if a == 'tpm' then
        local blip = GetFirstBlipInfoId(8)
        if not DoesBlipExist(blip) then nui('toast', { text = 'Jelölj ki egy pontot a térképen.', kind = 'err' }) return end
        local c = GetBlipInfoIdCoord(blip)
        close()
        teleport(c.x, c.y, 0.0, true)
    elseif a == 'noclip' then
        noclip = not noclip
        nui('toast', { text = noclip and 'Noclip BE (W/A/S/D, Q/E fel/le, Shift gyors)' or 'Noclip KI' })
        if noclip then close() end
    elseif a == 'invisible' then
        invisible = not invisible
        nui('toast', { text = invisible and 'Láthatatlan vagy' or 'Újra látható vagy' })
    elseif a == 'god' then
        god = not god
        nui('toast', { text = god and 'Halhatatlan vagy' or 'Már nem vagy halhatatlan' })
    elseif a == 'heal' then
        heal(); nui('toast', { text = 'Meggyógyultál' })
    elseif a == 'fix' then
        nui('toast', fix() and { text = 'Autó megjavítva' } or { text = 'Nincs autód a közelben', kind = 'err' })
    elseif a == 'car' and type(d.model) == 'string' then
        close()
        spawnCar(d.model)
    end
    nui('self', { self = { noclip = noclip, invisible = invisible, god = god } })
end)

-- ── a szerver kérései (a célpont gépén futnak) ──
RegisterNetEvent('hp:adm:tp', function(x, y, z) teleport(x, y, z, false) end)
RegisterNetEvent('hp:adm:heal', function() heal() Notify('Egy admin meggyógyított.') end)
RegisterNetEvent('hp:adm:fix', function() if fix() then Notify('Egy admin megjavította az autódat.') end end)
RegisterNetEvent('hp:adm:car', function(model) spawnCar(model) end)
RegisterNetEvent('hp:adm:freeze', function(on)
    frozenByAdmin = on
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    FreezeEntityPosition(ped, on)
    if veh ~= 0 then FreezeEntityPosition(veh, on) end
    Notify(on and 'Egy admin lefagyasztott.' or 'Újra mozoghatsz.')
end)

-- bejelentés a képernyő közepén
local announce = nil
RegisterNetEvent('hp:adm:announce', function(text, from)
    announce = { text = text, from = from, untilT = GetGameTimer() + 8000 }
    PlaySoundFrontend(-1, 'CHALLENGE_UNLOCKED', 'HUD_AWARDS', true)
    TriggerEvent('chat:addMessage', { color = { 255, 46, 126 }, args = { 'BEJELENTÉS', text } })
end)

-- napszak és NPC-k (a szerver küldi belépéskor és változáskor)
RegisterNetEvent('hp:world:time', function(t)
    if timeOverride and not t then NetworkClearClockTimeOverride() end
    timeOverride = t
end)
RegisterNetEvent('hp:world:npcs', function(off) Config.NoNPCs = off and true or false end)
CreateThread(function()
    TriggerServerEvent('hp:world:get')
    while true do
        if timeOverride then NetworkOverrideClockTime(timeOverride.h, timeOverride.m, 0) end
        Wait(1000)
    end
end)

-- ── folyamatos dolgok: noclip, láthatatlanság, halhatatlanság, fagyasztás, bejelentés ──
local function camDir()
    local r = GetGameplayCamRot(2)
    local x, z = math.rad(r.x), math.rad(r.z)
    return vector3(-math.sin(z) * math.abs(math.cos(x)), math.cos(z) * math.abs(math.cos(x)), math.sin(x))
end

CreateThread(function()
    local wasNoclip, wasInvisible, wasGod = false, false, false
    while true do
        local busy = noclip or invisible or god or frozenByAdmin or announce
        if not busy and not wasNoclip and not wasInvisible and not wasGod then
            Wait(300)
        else
            Wait(0)
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            local ent = (veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped) and veh or ped

            if noclip then
                FreezeEntityPosition(ent, true)
                SetEntityCollision(ent, false, false)
                SetEntityInvincible(ent, true)
                local p = GetEntityCoords(ent)
                local fwd = camDir()
                local right = vector3(fwd.y, -fwd.x, 0.0)
                local speed = IsControlPressed(0, 21) and 3.0 or (IsControlPressed(0, 19) and 0.25 or 1.0)
                local move = vector3(0.0, 0.0, 0.0)
                if IsControlPressed(0, 32) then move = move + fwd end
                if IsControlPressed(0, 33) then move = move - fwd end
                if IsControlPressed(0, 34) then move = move - right end
                if IsControlPressed(0, 35) then move = move + right end
                if IsControlPressed(0, 44) then move = move + vector3(0.0, 0.0, 1.0) end
                if IsControlPressed(0, 38) then move = move - vector3(0.0, 0.0, 1.0) end
                p = p + move * speed
                SetEntityCoordsNoOffset(ent, p.x, p.y, p.z, true, true, true)
                SetEntityHeading(ent, GetGameplayCamRot(2).z)
                SetEntityVisible(ent, false, false)
                DrawTxt(0.5, 0.93, 0.4, 'NOCLIP – W/A/S/D, Q fel, E le, Shift gyors, Alt lassú · F10 menü', 255, 255, 255, 220, true, 4)
                wasNoclip = true
            elseif wasNoclip then
                wasNoclip = false
                FreezeEntityPosition(ent, frozenByAdmin)
                SetEntityCollision(ent, true, true)
                SetEntityInvincible(ent, god)
                SetEntityVisible(ent, not invisible, false)
                if ent == ped then
                    local p = GetEntityCoords(ped)
                    local ok, gz = GetGroundZFor_3dCoord(p.x, p.y, p.z + 1.0, false)
                    if ok and p.z - gz < 3.0 then SetEntityCoordsNoOffset(ped, p.x, p.y, gz, false, false, false) end
                end
            end

            if invisible then
                SetEntityVisible(ped, false, false)
                if veh ~= 0 then SetEntityVisible(veh, false, false) end
                wasInvisible = true
            elseif wasInvisible then
                wasInvisible = false
                SetEntityVisible(ped, true, false)
                if veh ~= 0 then SetEntityVisible(veh, true, false) end
            end

            if god then
                SetEntityInvincible(ped, true)
                SetPlayerInvincible(PlayerId(), true)
                if veh ~= 0 then SetEntityInvincible(veh, true) end
                wasGod = true
            elseif wasGod then
                wasGod = false
                SetEntityInvincible(ped, false)
                SetPlayerInvincible(PlayerId(), false)
                if veh ~= 0 then SetEntityInvincible(veh, false) end
            end

            if frozenByAdmin then
                FreezeEntityPosition(ped, true)
                DisableAllControlActions(0)
                EnableControlAction(0, 1, true); EnableControlAction(0, 2, true); EnableControlAction(0, 245, true)
                DrawTxt(0.5, 0.88, 0.5, 'Egy admin lefagyasztott', 255, 80, 80, 255, true, 4)
            end

            if announce then
                if GetGameTimer() > announce.untilT then announce = nil
                else
                    DrawRect(0.5, 0.2, 0.6, 0.11, 10, 12, 18, 200)
                    DrawRect(0.5, 0.147, 0.6, 0.004, 255, 46, 126, 255)
                    DrawTxt(0.5, 0.158, 0.35, 'BEJELENTÉS · ' .. (announce.from or 'Admin'), 255, 46, 126, 255, true, 4)
                    DrawTxt(0.5, 0.185, 0.6, announce.text, 255, 255, 255, 255, true, 4)
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if open then SetNuiFocus(false, false) end
    local ped = PlayerPedId()
    if noclip then SetEntityCollision(ped, true, true) FreezeEntityPosition(ped, false) end
    SetEntityVisible(ped, true, false)
    SetEntityInvincible(ped, false)
end)

TriggerEvent('chat:addSuggestion', '/admin', 'Admin menü (F10)')
