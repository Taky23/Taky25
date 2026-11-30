-- Konténerek: megjelenítés, feltörés (ügyességi minijáték), jutalom

HP_Owned = {}             -- [autókulcs] = true
local props, blips = {}, {}
local cooldown = {}       -- [i] = GetGameTimer() ms, ameddig zárva
local cracking = nil
local locs = {}           -- [i] = aktuális hely indexe (a szervertől)

-- az i. konténer aktuális helye
local function locOf(i)
    local c = Config.Containers[i]
    if not c then return nil end
    if c.locations then return c.locations[locs[i] or 1] or c.locations[1] end
    return c
end

RegisterNetEvent('hp:cont:locs', function(l)
    for i, v in pairs(l or {}) do
        i = tonumber(i)
        if locs[i] ~= v then
            locs[i] = v
            if props and props[i] and DoesEntityExist(props[i]) then DeleteEntity(props[i]) end
            if props then props[i] = nil end
        end
    end
end)

RegisterNetEvent('hp:cont:tp', function(i)
    local l = locOf(i)
    if not l then return end
    local ped = PlayerPedId()
    local h = math.rad((l.heading or 0.0))
    SetEntityCoords(ped, l.x - math.sin(h) * -8.0, l.y + math.cos(h) * -8.0, l.z + 1.0, false, false, false, false)
    Notify(('%d. konténer (%d. hely)'):format(i, locs[i] or 1))
end)

local function groundZ(x, y, z)
    for _ = 1, 20 do
        RequestCollisionAtCoord(x, y, z)
        local ok, gz = GetGroundZFor_3dCoord(x, y, z + 2.0, false)
        if ok then return gz end
        Wait(50)
    end
    return z - 1.0
end

RegisterNetEvent('hp:owned:all', function(list)
    HP_Owned = {}
    for _, k in ipairs(list or {}) do HP_Owned[k] = true end
end)

RegisterNetEvent('hp:cont:state', function(t)
    local now = GetGameTimer()
    for i, sec in pairs(t or {}) do cooldown[tonumber(i)] = now + (tonumber(sec) or 0) * 1000 end
end)

RegisterNetEvent('hp:crack:denied', function(text) Notify(text) end)

RegisterNetEvent('hp:crack:go', function(i)
    local ped = PlayerPedId()
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_WELDING', 0, true)
    cracking = { i = i, step = 1, steps = 3, pos = 0.0, dir = 1, speed = 0.8,
                 zone = 0.2 + math.random() * 0.5, zw = 0.18, origin = GetEntityCoords(ped) }
    Notify('Feltörés: nyomd meg a SPACE-t, amikor a jelölő a zöld mezőben van (3×)!')
end)

RegisterNetEvent('hp:crack:reward', function(i)
    local c = Config.Containers[i]
    local car = c and Config.ContainerCars[c.car]
    local l = locOf(i)
    if not car or not l then return end
    CreateThread(function()
        local pos, heading
        if l.spawn then
            pos, heading = vector3(l.spawn.x, l.spawn.y, l.spawn.z), l.spawn.heading or 0.0
        else
            local found, np, nh = GetClosestVehicleNodeWithHeading(l.x, l.y, l.z, 1, 3.0, 0)
            if found and #(np - vector3(l.x, l.y, l.z)) < 60.0 then
                pos, heading = np, nh
            else
                local h = math.rad(l.heading or 0.0)
                pos, heading = vector3(l.x - math.sin(h) * 9.0, l.y + math.cos(h) * 9.0, l.z), l.heading or 0.0
            end
        end
        local veh = HP_SpawnCar(car, pos, heading, 'KONTENER')
        if veh then
            PlaySoundFrontend(-1, 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET', true)
            Notify(('Megszerezted: %s! Mostantól a garázsodban van.'):format(car.label))
        end
    end)
end)

local function stopCracking(failed)
    ClearPedTasks(PlayerPedId())
    if failed and cracking then
        TriggerServerEvent('hp:crack:fail', cracking.i)
        Notify('A zár nem engedett. Próbáld újra!')
        PlaySoundFrontend(-1, 'LOSER', 'HUD_AWARDS', true)
    end
    cracking = nil
end

-- minijáték
CreateThread(function()
    while true do
        if not cracking then
            Wait(200)
        else
            Wait(0)
            local ped = PlayerPedId()
            DisableControlAction(0, 22, true)  -- ugrás tiltva (a SPACE a minijátéké)
            local dt = GetFrameTime()
            local c = cracking
            c.pos = c.pos + c.dir * c.speed * dt
            if c.pos >= 1.0 then c.pos, c.dir = 1.0, -1 elseif c.pos <= 0.0 then c.pos, c.dir = 0.0, 1 end

            local x, y, w, h = 0.5, 0.82, 0.32, 0.028
            DrawRect(x, y, w + 0.006, h + 0.01, 0, 0, 0, 190)
            DrawRect(x - w / 2 + (c.zone + c.zw / 2) * w, y, c.zw * w, h, 60, 220, 110, 230)
            DrawRect(x - w / 2 + c.pos * w, y, 0.004, h + 0.012, 255, 255, 255, 255)
            DrawTxt(0.5, 0.765, 0.45, ('KONTÉNER FELTÖRÉSE  %d / %d  –  SPACE a zöld mezőnél'):format(c.step, c.steps), 255, 255, 255, 255, true, 4)

            if IsDisabledControlJustPressed(0, 22) then
                if c.pos >= c.zone and c.pos <= c.zone + c.zw then
                    PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
                    c.step = c.step + 1
                    if c.step > c.steps then
                        local i = c.i
                        stopCracking(false)
                        TriggerServerEvent('hp:crack:done', i)
                    else
                        c.zw = c.zw * 0.8
                        c.speed = c.speed * 1.3
                        c.zone = 0.05 + math.random() * (0.9 - c.zw)
                    end
                else
                    stopCracking(true)
                end
            end
            if cracking and (IsEntityDead(ped) or #(GetEntityCoords(ped) - c.origin) > 4.0 or HP_InRound()) then
                stopCracking(true)
            end
        end
    end
end)

-- konténerek lerakása, felirat, E gomb
CreateThread(function()
    TriggerServerEvent('hp:owned:get')
    TriggerServerEvent('hp:cont:state:get')
    TriggerServerEvent('hp:cont:locs:get')
    Wait(2000)
    for i, c in ipairs(Config.ContainerBlips and Config.Containers or {}) do
        local car = Config.ContainerCars[c.car]
        local l0 = locOf(i)
        local b = AddBlipForCoord(l0.x, l0.y, l0.z)
        SetBlipSprite(b, 677)
        SetBlipColour(b, 46)
        SetBlipScale(b, 0.85)
        SetBlipAsShortRange(b, false)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(HuFix('Konténer: ' .. (car and car.label or '?')))
        EndTextCommandSetBlipName(b)
        blips[i] = b
    end
    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local p = GetEntityCoords(ped)
        local now = GetGameTimer()
        for i, c in ipairs(Config.Containers or {}) do
            local l = locOf(i)
            local cpos = vector3(l.x, l.y, l.z)
            local d = #(p - cpos)
            if d < 200.0 and (not props[i] or not DoesEntityExist(props[i])) then
                local hash = GetHashKey(Config.ContainerProp or 'prop_container_03a')
                RequestModel(hash)
                local t = GetGameTimer()
                while not HasModelLoaded(hash) and GetGameTimer() - t < 5000 do Wait(20) end
                -- a te helyeidnél (van megadott kiálló) a /koord magassága számít; a többinél a talajt keressük
                local z
                if l.spawn then
                    z = l.z - 1.0
                    local ok, gz = GetGroundZFor_3dCoord(l.x, l.y, l.z + 0.3, false)
                    if ok and math.abs(gz - z) < 1.5 then z = gz end
                else
                    z = groundZ(l.x, l.y, l.z + 8.0)
                end
                local obj = CreateObject(hash, l.x, l.y, z, false, false, false)
                SetEntityHeading(obj, l.heading or 0.0)
                PlaceObjectOnGroundProperly(obj)
                FreezeEntityPosition(obj, true)
                SetEntityInvincible(obj, true)
                SetModelAsNoLongerNeeded(hash)
                props[i] = obj
            end
            if d < 7.0 and not cracking and not IsPedInAnyVehicle(ped, false) and not MenuIsOpen() then
                sleep = 0
                local car = Config.ContainerCars[c.car]
                local text
                if HP_Owned[c.car] then
                    text = ('Ez az autó már a tiéd: %s'):format(car and car.label or '?')
                elseif (cooldown[i] or 0) > now then
                    text = ('Konténer zárva – még %d perc'):format(math.ceil((cooldown[i] - now) / 60000))
                elseif HP_InRound() then
                    text = 'Üldözés vagy verseny közben nem lehet konténert törni.'
                else
                    text = ('~INPUT_CONTEXT~ Konténer feltörése (%s)'):format(car and car.label or '?')
                    if IsControlJustPressed(0, 38) then TriggerServerEvent('hp:crack:start', i) end
                end
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(HuFix(text))
                EndTextCommandDisplayHelp(0, false, true, -1)
            elseif d < 40.0 then
                sleep = math.min(sleep, 100)
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, o in pairs(props) do if DoesEntityExist(o) then DeleteEntity(o) end end
    if cracking then ClearPedTasks(PlayerPedId()) end
end)
