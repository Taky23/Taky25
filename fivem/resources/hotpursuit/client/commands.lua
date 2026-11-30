-- Alap parancsok (/dv, /car, /fix, /flip, /tpm, /heal) – kör közben tiltva

local function blocked()
    if HP_InRound() then
        Notify('Kör közben ez a parancs nem használható.')
        return true
    end
    return false
end

local function deleteVeh(veh)
    if veh == 0 or not DoesEntityExist(veh) then return false end
    NetworkRequestControlOfEntity(veh)
    local t = GetGameTimer()
    while not NetworkHasControlOfEntity(veh) and GetGameTimer() - t < 1000 do
        NetworkRequestControlOfEntity(veh)
        Wait(0)
    end
    SetEntityAsMissionEntity(veh, true, true)
    DeleteEntity(veh)
    return not DoesEntityExist(veh)
end

local function targetVeh()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then return veh end
    local p = GetEntityCoords(ped)
    local best, bestD = 0, 6.0
    for _, v in ipairs(GetGamePool('CVehicle')) do
        local d = #(GetEntityCoords(v) - p)
        if d < bestD then best, bestD = v, d end
    end
    return best
end

-- /dv – a jármű törlése, amiben ülsz vagy ami melletted áll
RegisterCommand('dv', function()
    if blocked() then return end
    local veh = targetVeh()
    if veh == 0 then Notify('Nincs autó a közelben.') return end
    if deleteVeh(veh) then Notify('Autó törölve.') else Notify('Nem sikerült törölni az autót.') end
end, false)

-- /car <modell> – bármilyen GTA-s vagy betöltött autó lehívása
RegisterCommand('car', function(_, args)
    if blocked() then return end
    local model = args[1]
    if not model then Notify('Használat: /car <modell>, pl. /car adder') return end
    local hash = GetHashKey(model)
    for _, car in pairs(Config.ContainerCars or {}) do
        if GetHashKey(car.model) == hash then
            Notify(('%s: konténeres autó, csak feltöréssel szerezhető meg (utána a garázsban).'):format(car.label))
            return
        end
    end
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then
        Notify(('Nincs ilyen autó: %s'):format(model))
        return
    end
    CreateThread(function()
        RequestModel(hash)
        local t = GetGameTimer()
        while not HasModelLoaded(hash) and GetGameTimer() - t < 30000 do Wait(50) end
        if not HasModelLoaded(hash) then Notify('Az autó nem töltődött be.') return end
        local ped = PlayerPedId()
        local old = GetVehiclePedIsIn(ped, false)
        if old ~= 0 then deleteVeh(old) end
        local p = GetEntityCoords(ped)
        local veh = CreateVehicle(hash, p.x, p.y, p.z + 0.5, GetEntityHeading(ped), true, false)
        SetModelAsNoLongerNeeded(hash)
        SetVehicleOnGroundProperly(veh)
        SetPedIntoVehicle(ped, veh, -1)
        ApplyCosmetics(veh, HPTunes[tostring(hash)])
        Notify(('Lehívva: %s'):format(model))
    end)
end, false)

-- /fix – javítás és mosás
RegisterCommand('fix', function()
    if blocked() then return end
    local veh = targetVeh()
    if veh == 0 then Notify('Nincs autó a közelben.') return end
    SetVehicleFixed(veh)
    SetVehicleDeformationFixed(veh)
    SetVehicleEngineHealth(veh, 1000.0)
    SetVehicleBodyHealth(veh, 1000.0)
    SetVehiclePetrolTankHealth(veh, 1000.0)
    SetVehicleDirtLevel(veh, 0.0)
    SetVehicleUndriveable(veh, false)
    Notify('Autó megjavítva.')
end, false)

-- /flip – felborult autó visszafordítása
RegisterCommand('flip', function()
    if blocked() then return end
    local veh = targetVeh()
    if veh == 0 then Notify('Nincs autó a közelben.') return end
    local r = GetEntityRotation(veh, 2)
    SetEntityRotation(veh, 0.0, 0.0, r.z, 2, true)
    SetVehicleOnGroundProperly(veh)
    Notify('Autó visszafordítva.')
end, false)

-- /tpm – teleport a térképen kijelölt pontra
RegisterCommand('tpm', function()
    if blocked() then return end
    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then Notify('Jelölj ki egy pontot a térképen (jobb klikk).') return end
    local c = GetBlipInfoIdCoord(blip)
    CreateThread(function()
        local ped = PlayerPedId()
        local ent = GetVehiclePedIsIn(ped, false)
        if ent == 0 or GetPedInVehicleSeat(ent, -1) ~= ped then ent = ped end
        FreezeEntityPosition(ent, true)
        for z = 1000.0, 0.0, -50.0 do
            SetEntityCoordsNoOffset(ent, c.x, c.y, z, false, false, false)
            RequestCollisionAtCoord(c.x, c.y, z)
            Wait(30)
            local ok, gz = GetGroundZFor_3dCoord(c.x, c.y, z, false)
            if ok then
                SetEntityCoordsNoOffset(ent, c.x, c.y, gz + 1.0, false, false, false)
                break
            end
        end
        FreezeEntityPosition(ent, false)
        Notify('Teleportálva.')
    end)
end, false)

-- /heal – életerő és páncél
RegisterCommand('heal', function()
    if blocked() then return end
    local ped = PlayerPedId()
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    ClearPedBloodDamage(ped)
    Notify('Meggyógyultál.')
end, false)

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    TriggerEvent('chat:addSuggestion', '/dv', 'Autó törlése (amiben ülsz / ami melletted van)')
    TriggerEvent('chat:addSuggestion', '/car', 'Autó lehívása', { { name = 'modell', help = 'pl. adder, zentorno, jesko2020' } })
    TriggerEvent('chat:addSuggestion', '/fix', 'Autó javítása')
    TriggerEvent('chat:addSuggestion', '/flip', 'Felborult autó visszafordítása')
    TriggerEvent('chat:addSuggestion', '/tpm', 'Teleport a térképen kijelölt pontra')
    TriggerEvent('chat:addSuggestion', '/heal', 'Gyógyulás')
end)

-- /koord – kiírja, hol állsz (garázsosok, tuning-telepek helyének megadásához)
RegisterCommand('koord', function()
    local ped = PlayerPedId()
    local ent = GetVehiclePedIsIn(ped, false)
    if ent == 0 then ent = ped end
    local c = GetEntityCoords(ent)
    local h = GetEntityHeading(ent)
    local line = ('x = %.1f, y = %.1f, z = %.1f, heading = %.1f'):format(c.x, c.y, c.z, h)
    TriggerEvent('chat:addMessage', { color = { 120, 220, 255 }, args = { 'Koordináta', line } })
    print('[koord] ' .. line)
    Notify('Koordináta kiírva a chatbe és az F8 konzolba.')
end, false)

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    TriggerEvent('chat:addSuggestion', '/koord', 'Kiírja, hol állsz (x, y, z, irány)')
end)
