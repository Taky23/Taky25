-- ╔══════════════════════════════════════════════════════════════╗
-- ║  DRIFT RENDSZER (solo / haverokkal)                           ║
-- ║  - /drift <név>  : drift autó lehívása drift-handlinggel      ║
-- ║  - valós idejű pontozás (szög × sebesség × combo) + HUD       ║
-- ║  - legjobb eredmény mentése (eszközön)                        ║
-- ╚══════════════════════════════════════════════════════════════╝

-- ─── Drift autók (base-game, hátsókerék, driftre jó) ───
local DRIFT_CARS = {
    ['zr350']   = 'zr350',      -- Annis ZR350 (Tuners) – alap, kiváló drifter
    ['futo']    = 'futo',       -- Karin Futo (AE86)
    ['futogtx'] = 'futo2',      -- Karin Futo GTX
    ['tampa']   = 'tampa3',     -- Declasse Drift Tampa
    ['remus']   = 'remus',      -- Annis Remus
    ['chino']   = 'chino2',     -- Vapid Chino Custom
    ['previon'] = 'previon',    -- Annis Previon
    ['comet']   = 'comet2',     -- Pfister Comet
    ['bmw1m']   = '1m',         -- BMW 1M stance (addon: 1mdrift) – ha fut a resource
    ['s13']     = 'ns134',      -- Nissan Silvia S13 (addon: ns134) – ha fut a resource
    ['e46']     = 'hdxbmwe46',  -- BMW M3 E46 drift (addon: hdxbmwe46) – ha fut a resource
}
local DEFAULT_CAR = 'zr350'

-- ─── Drift-handling profil (hátsókerék, csúszós far, nagy kormányszög) ───
local DRIFT_H = {
    fDriveBiasFront            = 0.0,    -- tiszta hátsókerék-hajtás
    fInitialDriveForce         = 0.40,
    fInitialDriveMaxFlatVel    = 165.0,
    fTractionCurveMax          = 2.35,   -- kevesebb tapadás → könnyen megcsúszik
    fTractionCurveMin          = 1.65,
    fTractionCurveLateral      = 18.0,
    fTractionBiasFront         = 0.515,  -- picit hátra-csúszós (oversteer)
    fLowSpeedTractionLossMult  = 1.30,
    fTractionLossMult          = 1.45,
    fSteeringLock              = 48.0,   -- nagy kormányszög → counter-steer
    fBrakeForce                = 1.10,
    fHandBrakeForce            = 2.20,   -- erős kézifék → drift-indítás
}

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, true)
end

local function applyDriftHandling(veh)
    if not DoesEntityExist(veh) then return end
    for field, value in pairs(DRIFT_H) do
        SetVehicleHandlingFloat(veh, 'CHandlingData', field, value + 0.0)
    end
end

-- a lehívott drift autókat nyilvántartjuk, hogy a handling ne kopjon le
local DRIFT_VEHS = {}

local function spawnDrift(model)
    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then
        notify('~r~Ismeretlen drift autó: ' .. model); return
    end
    RequestModel(hash)
    local t0 = GetGameTimer()
    while not HasModelLoaded(hash) do
        Wait(10)
        if GetGameTimer() - t0 > 10000 then notify('~r~Nem töltődött be: ' .. model); return end
    end
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local veh = CreateVehicle(hash, pos.x, pos.y, pos.z + 1.0, heading, true, false)
    SetVehicleOnGroundProperly(veh)
    SetVehicleHasBeenOwnedByPlayer(veh, true)
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleNeedsToBeHotwired(veh, false)
    SetVehRadioStation(veh, 'OFF')
    SetVehicleNumberPlateText(veh, 'DRIFT')
    TaskWarpPedIntoVehicle(ped, veh, -1)
    applyDriftHandling(veh)
    DRIFT_VEHS[veh] = true
    SetModelAsNoLongerNeeded(hash)
    notify('~g~Drift autó lehívva! ~w~(' .. model .. ')')
end

RegisterCommand('drift', function(_, args)
    local arg = (args[1] or ''):lower()
    if arg == 'list' then
        local names = {}
        for alias, _ in pairs(DRIFT_CARS) do names[#names + 1] = alias end
        table.sort(names)
        notify('~y~Drift autók: ~w~' .. table.concat(names, ', '))
        return
    end
    local model = DEFAULT_CAR
    if arg ~= '' then model = DRIFT_CARS[arg] or arg end
    spawnDrift(model)
end, false)

-- a drift-handling folyamatos fenntartása (respawn/tuning ne törölje)
CreateThread(function()
    while true do
        Wait(3000)
        for veh in pairs(DRIFT_VEHS) do
            if DoesEntityExist(veh) then applyDriftHandling(veh)
            else DRIFT_VEHS[veh] = nil end
        end
    end
end)

-- ═══════════════════════════════════════════════════════════════
--  DRIFT PONTOZÁS
-- ═══════════════════════════════════════════════════════════════
local best = 0
do
    local saved = GetResourceKvpInt('drift_best')
    if saved and saved > 0 then best = saved end
end

local current  = 0        -- aktuális (még nem bankolt) drift pontszám
local combo    = 1.0      -- szorzó
local idleBank = 0.0      -- mióta nem driftelünk (mp) – bankoláshoz
local flash    = 0        -- bankolás-villanás időbélyeg

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi else return v end end

CreateThread(function()
    local last = GetGameTimer()
    while true do
        Wait(0)
        local now = GetGameTimer()
        local dt = (now - last) / 1000.0
        last = now
        if dt <= 0.0 then dt = 0.001 end

        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        local drifting = false

        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            local vel = GetEntityVelocity(veh)
            local speed = math.sqrt(vel.x * vel.x + vel.y * vel.y)   -- vízszintes m/s
            local fwd = GetEntityForwardVector(veh)
            local fmag = math.sqrt(fwd.x * fwd.x + fwd.y * fwd.y)

            if speed > 7.0 and fmag > 0.01 and not IsEntityInAir(veh)
               and GetEntitySpeedVector(veh, true).y > 0.0 then      -- előre haladunk
                local cosang = (fwd.x * vel.x + fwd.y * vel.y) / (fmag * speed)
                local ang = math.deg(math.acos(clamp(cosang, -1.0, 1.0)))
                if ang > 12.0 and ang < 90.0 then
                    drifting = true
                    current = current + (ang * speed * dt * 0.45 * combo)
                    combo = clamp(combo + dt * 0.6, 1.0, 5.0)         -- tartott drift → nő a szorzó
                end
            end
            -- nagy ütközés → combo nullázódik
            if HasEntityCollidedWithAnything(veh) and combo > 1.5 then
                combo = 1.0
            end
        end

        if drifting then
            idleBank = 0.0
        elseif current > 0 then
            idleBank = idleBank + dt
            if idleBank > 0.8 then                                    -- kiegyenesedtünk → bank
                if math.floor(current) > best then
                    best = math.floor(current)
                    SetResourceKvpInt('drift_best', best)
                end
                current = 0; combo = 1.0; idleBank = 0.0; flash = now
            end
        end
    end
end)

-- ─── HUD kirajzolás ───
local function drawText(x, y, scale, text, r, g, b, a, center)
    SetTextFont(4); SetTextScale(scale, scale)
    SetTextColour(r, g, b, a)
    SetTextOutline()
    if center then SetTextCentre(true) end
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

CreateThread(function()
    while true do
        Wait(0)
        local ped = PlayerPedId()
        if IsPedInAnyVehicle(ped, false) then
            if current > 0 then
                drawText(0.5, 0.80, 0.9, string.format('%d', math.floor(current)), 255, 255, 255, 255, true)
                drawText(0.5, 0.855, 0.5, string.format('x%.1f', combo), 255, 190, 60, 255, true)
            end
            drawText(0.5, 0.91, 0.42, 'Legjobb: ' .. best, 180, 180, 180, 220, true)
            -- bankolás-villanás
            if flash > 0 and (GetGameTimer() - flash) < 1200 then
                drawText(0.5, 0.74, 0.6, '+ BANKOLVA', 80, 230, 120, 255, true)
            end
        end
    end
end)
