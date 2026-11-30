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
                -- gázelvétel magas fordulaton: indul egy sorozat
                if wasOnGas and not onGas and rpm > 0.65 and GetEntitySpeed(veh) > 5.0 then
                    burst = math.random(3, 7)
                    nextPop = now
                end
                wasOnGas = onGas
                if burst > 0 and now >= nextPop then
                    if not HasNamedPtfxAssetLoaded('core') then RequestNamedPtfxAsset('core') end
                    pop(veh)
                    burst = burst - 1
                    nextPop = now + math.random(60, 180)
                end
                Wait(0)
            else
                Wait(300)
            end
        else
            lastVeh, wasOnGas, burst = 0, false, 0
            Wait(500)
        end
    end
end)

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    TriggerEvent('chat:addSuggestion', '/antilag', 'Antilag be/ki (pukkanó, lángot köpő kipufogó)')
end)
