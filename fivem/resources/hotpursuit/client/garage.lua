-- Garázsos NPC: Alt (ox_target) vagy E gomb

HP_ProtectedPeds = {}
local garagePeds = {}
local targeted = {}

local function addTarget(i, g)
    local ok = pcall(function()
        exports.ox_target:addLocalEntity(garagePeds[i], {
            {
                name = 'hp_garage',
                icon = 'fa-solid fa-warehouse',
                label = 'Garázs: autó kikérése',
                distance = 3.0,
                onSelect = function() HP_OpenGarage(g.spawn) end,
            },
        })
    end)
    targeted[i] = ok and garagePeds[i] or nil
end

-- A /koord állva a test közepét adja (kb. 1 m-rel a talaj fölött). A talajt a megadott
-- magasságból lefelé keressük (így tető vagy tornác nem zavar be); ha nem talál, z - 1.0.
local function groundZ(x, y, z)
    local want = z - 1.0
    for _ = 1, 20 do
        RequestCollisionAtCoord(x, y, z)
        local ok, gz = GetGroundZFor_3dCoord(x, y, z + 0.3, false)
        if ok and math.abs(gz - want) < 1.5 then return gz end
        Wait(50)
    end
    return want
end

local function hasTarget()
    return GetResourceState('ox_target') == 'started'
end

local function spawnGaragePed(g)
    local hash = GetHashKey(g.ped)
    RequestModel(hash)
    local t = GetGameTimer()
    while not HasModelLoaded(hash) and GetGameTimer() - t < 10000 do Wait(50) end
    local z = groundZ(g.x, g.y, g.z)
    local ped = CreatePed(4, hash, g.x, g.y, z, g.heading, false, false)
    SetModelAsNoLongerNeeded(hash)
    SetEntityAsMissionEntity(ped, true, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    HP_ProtectedPeds[ped] = true
    return ped
end

CreateThread(function()
    Wait(2000)
    for i, g in ipairs(Config.Garages or {}) do
        local b = AddBlipForCoord(g.x, g.y, g.z)
        SetBlipSprite(b, 357)
        SetBlipColour(b, 3)
        SetBlipScale(b, 0.8)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(HuFix(g.name or 'Garázs'))
        EndTextCommandSetBlipName(b)
        garagePeds[i] = spawnGaragePed(g)
    end

    while true do
        local sleep = 500
        local me = PlayerPedId()
        local p = GetEntityCoords(me)
        for i, g in ipairs(Config.Garages or {}) do
            local ped = garagePeds[i]
            if not ped or not DoesEntityExist(ped) then
                garagePeds[i] = spawnGaragePed(g)
            elseif hasTarget() and targeted[i] ~= ped then
                addTarget(i, g)
            elseif not hasTarget() and not IsPedInAnyVehicle(me, false) and not MenuIsOpen() then
                -- ox_target nélkül: E gomb a garázsos mellett
                local d = #(p - GetEntityCoords(ped))
                if d < 2.5 then
                    sleep = 0
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(HuFix('~INPUT_CONTEXT~ Garázs: autó kikérése'))
                    EndTextCommandDisplayHelp(0, false, true, -1)
                    if IsControlJustPressed(0, 38) then HP_OpenGarage(g.spawn) end
                elseif d < 15.0 then
                    sleep = 100
                end
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, ped in pairs(garagePeds) do
        if DoesEntityExist(ped) then DeleteEntity(ped) end
    end
end)
