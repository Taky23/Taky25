-- Motorhangok: a configban megadott GTA-s motorhang minden ilyen autón (mindenki ezt hallja)

local byHash = {}
local done = {}   -- [jármű] = modell-hash, amire már beállítottuk

CreateThread(function()
    if not Config.CarSounds then return end
    for _, list in ipairs({ Config.RacerCars, Config.CopCars }) do
        for _, car in ipairs(list or {}) do
            if car.sound then
                byHash[GetHashKey(car.model)] = car.sound
                for _, m in ipairs(car.alt or {}) do byHash[GetHashKey(m)] = car.sound end
            end
        end
    end
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for _, veh in ipairs(GetGamePool('CVehicle')) do
            local h = GetEntityModel(veh)
            local snd = byHash[h]
            if snd and done[veh] ~= h and #(GetEntityCoords(veh) - me) < 300.0 then
                ForceUseAudioGameObject(veh, snd)
                done[veh] = h
            end
        end
        for veh in pairs(done) do
            if not DoesEntityExist(veh) then done[veh] = nil end
        end
        Wait(1500)
    end
end)
