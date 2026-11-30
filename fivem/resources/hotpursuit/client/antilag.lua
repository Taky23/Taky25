-- Antilag: gázelvételkor, magas fordulaton pukkan és lángot köp a kipufogó (a többiek is látják)

local KVP = 'hp_antilag'
local enabled = GetResourceKvpInt(KVP) == 1
local EXHAUSTS = { 'exhaust', 'exhaust_2', 'exhaust_3', 'exhaust_4', 'exhaust_5', 'exhaust_6', 'exhaust_7', 'exhaust_8' }

RegisterCommand('antilag', function()
    enabled = not enabled
    SetResourceKvpInt(KVP, enabled and 1 or 0)
    Notify(enabled and 'Antilag BE – durr! 🔥' or 'Antilag KI')
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if veh ~= 0 then pcall(EnableVehicleExhaustPops, veh, enabled) end
end, false)

local fx = StartNetworkedParticleFxNonLoopedOnEntityBone or StartParticleFxNonLoopedOnEntityBone
peakRpm = 0.0

-- hangos durranás (a játék UI-ja generálja); volume 0..1
local function bang(volume)
    SendNUIMessage({ action = 'pop', volume = volume })
end

-- más játékos autójának durranása: a távolsággal halkul
RegisterNetEvent('hp:antilag:pop', function(src, x, y, z)
    if src == GetPlayerServerId(PlayerId()) then return end
    local d = #(GetEntityCoords(PlayerPedId()) - vector3(x, y, z))
    if d < 80.0 then bang(math.max(0.05, 1.0 - d / 80.0)) end
end)

local function pop(veh)
    for _, b in ipairs(EXHAUSTS) do
        local idx = GetEntityBoneIndexByName(veh, b)
        if idx ~= -1 then
            UseParticleFxAssetNextCall('core')
            fx('veh_backfire', veh, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, idx, 1.2, false, false, false)
        end
    end
end

CreateThread(function()
    RequestNamedPtfxAsset('core')
    local lastVeh, wasOnGas, burst, nextPop = 0, false, 0, 0
    local lastGear = 0
    peakRpm = 0.0
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            if veh ~= lastVeh then
                lastVeh = veh
                pcall(EnableVehicleExhaustPops, veh, enabled)
            end
            if enabled then
                local now = GetGameTimer()
                local onGas = IsControlPressed(0, 71)
                local rpm = GetVehicleCurrentRpm(veh)
                if onGas then peakRpm = math.max(peakRpm, rpm) end
                -- gázelvétel magas fordulaton: indul egy sorozat
                if wasOnGas and not onGas and (rpm > 0.65 or peakRpm > 0.75) then
                    burst = math.random(3, 7)
                    nextPop = now
                end
                -- felváltáskor egy durranás
                local gear = GetVehicleCurrentGear(veh)
                if gear > lastGear and lastGear >= 1 and burst == 0 then
                    burst = 1
                    nextPop = now
                end
                lastGear = gear
                wasOnGas = onGas
                if onGas == false and burst == 0 then peakRpm = 0.0 end
                if burst > 0 and now >= nextPop then
                    if not HasNamedPtfxAssetLoaded('core') then RequestNamedPtfxAsset('core') end
                    pop(veh)
                    bang(1.0)
                    local c = GetEntityCoords(veh)
                    TriggerServerEvent('hp:antilag:pop', c.x, c.y, c.z)
                    burst = burst - 1
                    nextPop = now + math.random(60, 180)
                end
                Wait(0)
            else
                Wait(300)
            end
        else
            lastVeh, wasOnGas, burst, lastGear = 0, false, 0, 0
            Wait(500)
        end
    end
end)

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    TriggerEvent('chat:addSuggestion', '/antilag', 'Antilag be/ki (pukkanó, lángot köpő kipufogó)')
end)
