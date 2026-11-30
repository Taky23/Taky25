-- Stabilizátor: a Config.ContainerCars-ban stabilizer = true autóknál
--   * nagy sebességnél erősebb gravitáció = leszorítóerő (jobban tapad, nem emelkedik fel)
--   * ha oldalra billen, visszafogja a billenés sebességét (nem dobja fel magát kanyarban)

local stab = {}
for _, c in pairs(Config.ContainerCars or {}) do
    if c.stabilizer then stab[GetHashKey(c.model)] = true end
end
for _, c in ipairs(Config.RacerCars or {}) do
    if c.stabilizer then stab[GetHashKey(c.model)] = true end
end

local lastVeh = 0

local function reset(veh)
    if veh ~= 0 and DoesEntityExist(veh) then SetVehicleGravityAmount(veh, 9.8) end
end

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and stab[GetEntityModel(veh)] then
            lastVeh = veh
            local kmh = GetEntitySpeed(veh) * 3.6
            local onGround = IsVehicleOnAllWheels(veh) or (GetEntityHeightAboveGround(veh) < 1.2)

            -- leszorítóerő
            local g = 9.8
            if kmh > 60 and onGround then
                g = math.min(Config.StabMaxGravity or 16.0, 9.8 + (kmh - 60) * (Config.StabDownforce or 0.035))
            end
            SetVehicleGravityAmount(veh, g)

            -- billenésgátló: a hossztengely körüli forgást fékezi, a kanyarodást (függőleges tengely) nem
            if kmh > 25 and onGround then
                local roll = GetEntityRoll(veh)
                if math.abs(roll) > 6.0 then
                    local av = GetEntityRotationVelocity(veh)
                    local fwd = GetEntityForwardVector(veh)
                    local rr = av.x * fwd.x + av.y * fwd.y + av.z * fwd.z
                    local k = Config.StabRollDamp or 0.6
                    SetEntityAngularVelocity(veh, av.x - fwd.x * rr * k, av.y - fwd.y * rr * k, av.z - fwd.z * rr * k)
                end
            end
            Wait(0)
        else
            if lastVeh ~= 0 then reset(lastVeh); lastVeh = 0 end
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then reset(lastVeh) end
end)
