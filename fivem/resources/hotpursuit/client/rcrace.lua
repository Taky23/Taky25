-- RC Bandito verseny – kliens oldal
-- Időfutam: a pici RC Banditóval egy méretarányos ovál pályán, körökre.
-- /rcverseny, /rcverseny ki, /rcverseny top

local R = Config.RCRace
local active = false
local saved = nil
local veh = nil
local cones = {}
local track = nil          -- checkpoint pontok { {x,y,z}, ... }
local nextIdx = 2
local lap = 0
local startAt = 0
local racing = false       -- a visszaszámlálás után true
local cpResume = nil       -- { x, y, z, h } – reset ide
local flipSince = 0

local CONE = 'prop_roadcone02a'

local function fmt(ms) return FormatTime(ms) end

local function groundAt(x, y, z)
    RequestCollisionAtCoord(x, y, z)
    local t = GetGameTimer()
    for h = z + 40.0, z - 20.0, -4.0 do
        local ok, gz = GetGroundZFor_3dCoord(x, y, h, false)
        if ok then return gz end
        if GetGameTimer() - t > 1200 then break end
    end
    return z
end

local function buildTrack()
    local pts = {}
    local n = R.points
    for i = 0, n - 1 do
        local a = (i / n) * 2.0 * math.pi
        pts[#pts + 1] = {
            x = R.center.x + math.cos(a) * R.radiusX,
            y = R.center.y + math.sin(a) * R.radiusY,
            z = R.center.z,
            a = a,
        }
    end
    return pts
end

local function headingFromTo(ax, ay, bx, by)
    return math.deg(math.atan(-(bx - ax), (by - ay)))
end

local function loadModel(m)
    local h = GetHashKey(m)
    if not IsModelValid(h) then return nil end
    RequestModel(h)
    local t = GetGameTimer()
    while not HasModelLoaded(h) do Wait(0); if GetGameTimer() - t > 6000 then break end end
    return HasModelLoaded(h) and h or nil
end

local function spawnCones(gz)
    if #cones > 0 then return end
    local mh = loadModel(CONE)
    if not mh then return end
    local n = #track
    for i, p in ipairs(track) do
        -- a pálya érintőjére merőleges irány (kapu)
        local tangent = -(R.radiusX) * math.sin(p.a)
        local tangenty = (R.radiusY) * math.cos(p.a)
        local len = math.sqrt(tangent * tangent + tangenty * tangenty)
        if len < 0.001 then len = 1.0 end
        local px, py = -tangenty / len, tangent / len   -- merőleges
        for _, s in ipairs({ -1, 1 }) do
            local cx = p.x + px * R.gateHalf * s
            local cy = p.y + py * R.gateHalf * s
            local obj = CreateObject(mh, cx, cy, gz + 1.0, false, false, false)
            PlaceObjectOnGroundProperly(obj)
            FreezeEntityPosition(obj, true)
            SetEntityCollision(obj, true, true)
            cones[#cones + 1] = obj
        end
        if i % 6 == 0 then Wait(0) end
    end
    SetModelAsNoLongerNeeded(mh)
end

local function clearCones()
    for _, o in ipairs(cones) do if DoesEntityExist(o) then DeleteEntity(o) end end
    cones = {}
end

local function spawnCarAt(x, y, z, h)
    local m = loadModel(R.model)
    if not m then return end
    local gz = groundAt(x, y, z)
    veh = CreateVehicle(m, x, y, gz + 1.0, h, false, false)
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleOnGroundProperly(veh)
    SetVehicleEngineOn(veh, true, true, false)
    SetModelAsNoLongerNeeded(m)
end

local function resetCar()
    if not (veh and DoesEntityExist(veh)) or not cpResume then return end
    SetEntityVelocity(veh, 0.0, 0.0, 0.0)
    SetVehicleForwardSpeed(veh, 0.0)
    local gz = groundAt(cpResume.x, cpResume.y, cpResume.z)
    SetEntityCoordsNoOffset(veh, cpResume.x, cpResume.y, gz + 1.0, false, false, false)
    SetEntityRotation(veh, 0.0, 0.0, cpResume.h, 2, true)
    SetVehicleEngineOn(veh, true, true, false)
    local ped = PlayerPedId()
    if GetVehiclePedIsIn(ped, false) ~= veh then SetPedIntoVehicle(ped, veh, -1) end
end

function HP_RCActive() return active end

local function drawTxt(x, y, scale, text)
    SetTextFont(4); SetTextScale(scale, scale); SetTextColour(255, 255, 255, 230)
    SetTextOutline(); SetTextCentre(true); SetTextEntry('STRING')
    AddTextComponentSubstringPlayerName(HuFix and HuFix(text) or text)
    DrawText(x, y)
end

local function startCountdown()
    racing = false
    FreezeEntityPosition(veh, true)
    for i = R.countdown, 1, -1 do
        local t0 = GetGameTimer()
        PlaySoundFrontend(-1, 'MP_5_SECOND_TIMER', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
        while GetGameTimer() - t0 < 1000 do
            if not active then return end
            drawTxt(0.5, 0.42, 1.4, tostring(i))
            Wait(0)
        end
    end
    if not active then return end
    FreezeEntityPosition(veh, false)
    PlaySoundFrontend(-1, 'GO', 'HUD_MINI_GAME_SOUNDSET', true)
    racing = true
    startAt = GetGameTimer()
end

local function enter()
    if active then return end
    if HP_InRound() then Notify('Üldözés / verseny / parkour közben nem lehet.') return end
    if HP_TuningOpen and HP_TuningOpen() then return end
    if HP_FFALeave then HP_FFALeave() end
    if HP_ParkourLeave then HP_ParkourLeave() end
    if HP_CarParkLeave then HP_CarParkLeave() end
    track = track or buildTrack()

    local ped = PlayerPedId()
    local cur = GetVehiclePedIsIn(ped, false)
    if cur ~= 0 then TaskLeaveVehicle(ped, cur, 16); Wait(200); ped = PlayerPedId() end
    saved = { coords = GetEntityCoords(ped), heading = GetEntityHeading(ped), health = GetEntityHealth(ped) }

    active = true
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end

    -- a talaj collisionjét betöltjük a pálya közepén, és onnan vesszük a pontos magasságot
    ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, R.center.x, R.center.y, R.center.z, false, false, false)
    FreezeEntityPosition(ped, true)
    local t0 = GetGameTimer()
    RequestCollisionAtCoord(R.center.x, R.center.y, R.center.z)
    while not HasCollisionLoadedAroundEntity(ped) and GetGameTimer() - t0 < 3000 do
        RequestCollisionAtCoord(R.center.x, R.center.y, R.center.z)
        Wait(0)
    end
    local gz = groundAt(R.center.x, R.center.y, R.center.z + 3.0)
    for _, p in ipairs(track) do p.z = gz end

    spawnCones(gz)

    local s = track[1]
    local nx = track[2]
    local h = headingFromTo(s.x, s.y, nx.x, nx.y)
    nextIdx, lap, racing = 2, 0, false
    cpResume = { x = s.x, y = s.y, z = gz, h = h }
    spawnCarAt(s.x, s.y, gz, h)
    FreezeEntityPosition(ped, false)
    ped = PlayerPedId()
    if veh and DoesEntityExist(veh) then SetPedIntoVehicle(ped, veh, -1) end
    DoScreenFadeIn(300)
    Notify(('~y~RC Bandito verseny~s~ – %d kör. Reset: ~b~X~s~. Kilépés: /rcverseny ki'):format(R.laps))
    CreateThread(startCountdown)
end

local function restore(silent)
    if not active then return end
    active = false
    racing = false
    local ped = PlayerPedId()
    DoScreenFadeOut(200)
    while not IsScreenFadedOut() do Wait(0) end
    if veh and DoesEntityExist(veh) then DeleteEntity(veh) end
    veh = nil
    clearCones()
    if saved then
        SetEntityCoordsNoOffset(ped, saved.coords.x, saved.coords.y, saved.coords.z, false, false, false)
        SetEntityHeading(ped, saved.heading)
    end
    saved = nil
    DoScreenFadeIn(300)
    if not silent then Notify('Kiléptél az RC Bandito versenyből.') end
end

function HP_RCLeave() if active then restore(true) end end

-- ── fő ciklus ──
CreateThread(function()
    while true do
        if not active then
            Wait(500)
        else
            Wait(0)
            local ped = PlayerPedId()
            if not (veh and DoesEntityExist(veh)) then Wait(0)
            else
                -- felborulás-javítás
                if IsEntityUpsidedown(veh) then
                    if flipSince == 0 then flipSince = GetGameTimer()
                    elseif GetGameTimer() - flipSince > 1500 then SetVehicleOnGroundProperly(veh); flipSince = 0 end
                else
                    flipSince = 0
                end
                -- reset gomb (X)
                if IsControlJustPressed(0, 73) then resetCar() end

                if racing then
                    local cp = track[nextIdx]
                    local vp = GetEntityCoords(veh)
                    local ddx, ddy = vp.x - cp.x, vp.y - cp.y
                    if (ddx * ddx + ddy * ddy) < (R.cpRadius * R.cpRadius) then
                        -- checkpoint teljesítve
                        local h = headingFromTo(cp.x, cp.y, track[nextIdx % #track + 1].x, track[nextIdx % #track + 1].y)
                        cpResume = { x = cp.x, y = cp.y, z = cp.z, h = h }
                        if nextIdx == 1 then
                            lap = lap + 1
                            if lap >= R.laps then
                                local secs = GetGameTimer() - startAt
                                TriggerServerEvent('hp:rc:finish', secs)
                                PlaySoundFrontend(-1, 'Mission_Pass_Notify', 'DLC_HEISTS_GENERAL_FRONTEND_SOUNDS', true)
                                Notify(('~g~CÉL!~s~ %d kör kész! Idő: %s'):format(R.laps, fmt(secs)))
                                restore(true)
                            else
                                PlaySoundFrontend(-1, 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET', true)
                                Notify(('%d. kör kész!'):format(lap))
                            end
                        else
                            PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
                        end
                        nextIdx = nextIdx % #track + 1
                    end
                end
            end
        end
    end
end)

-- ── marker + HUD ──
CreateThread(function()
    while true do
        if active and track then
            Wait(0)
            if racing then
                local cp = track[nextIdx]
                DrawMarker(1, cp.x, cp.y, cp.z - 0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                    3.0, 3.0, 4.0, 90, 200, 255, 110, false, false, 2, false, nil, nil, false)
                drawTxt(0.5, 0.035, 0.5, ('RC Bandito   Kör %d / %d   %s'):format(math.min(lap + 1, R.laps), R.laps, fmt(GetGameTimer() - startAt)))
            end
        else
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and active then
        if veh and DoesEntityExist(veh) then DeleteEntity(veh) end
        clearCones()
    end
end)

RegisterCommand('rcverseny', function(_, args)
    local sub = (args[1] or ''):lower()
    if sub == 'ki' or sub == 'kilep' or sub == 'kilép' then
        if active then restore() else Notify('Nem vagy az RC versenyben.') end
    elseif sub == 'top' then
        TriggerServerEvent('hp:rc:top')
    elseif sub == '' or sub == 'be' then
        enter()
    else
        Notify('/rcverseny – belépés | /rcverseny ki – kilépés | /rcverseny top – ranglista')
    end
end, false)

TriggerEvent('chat:addSuggestion', '/rcverseny', 'RC Bandito verseny (mini autó, ovál pálya)', { { name = 'ki | top', help = 'üresen = belépés' } })
