-- Égi Parkour – kliens oldal
-- Magasan a levegőben felépített, nagyon nehéz parkour sok szakasszal.
-- A pálya determinisztikus (seed alapján), így minden kliens ugyanazt építi.
-- Leesés = vissza az utolsó checkpointhoz. /parkour, /parkour ki, /parkour top

local P = Config.Parkour
local active = false
local saved = nil           -- { coords, heading, health }
local course = nil          -- { plats = {...}, cps = {...} }
local objs = {}             -- lerakott propok (helyi objektumok)
local lastCp = 0            -- hányadik checkpointot értük el (0 = start)
local cpPos = nil           -- { x, y, z, h } – ide dob vissza eséskor
local startAt = 0

local CONTAINER = 'prop_container_01a'
local BEAM      = 'prop_barier_conc_05b'

local function lerp(a, b, t) return a + (b - a) * t end
local function fmt(ms) return FormatTime(ms) end

-- ── a pálya felépítése (determinisztikus, saját LCG véletlennel) ──
local function build()
    local plats, cps = {}, {}
    local s = P.seed % 2147483648
    local function rnd() s = (s * 1103515245 + 12345) % 2147483648; return s / 2147483648 end
    local function rr(a, b) return a + (b - a) * rnd() end

    local ang = P.firstHeading + 0.0
    local cx, cy, cz = P.base.x, P.base.y, P.base.z

    -- start platform (széles, biztos)
    plats[#plats + 1] = { x = cx, y = cy, z = cz, h = ang + 90.0, kind = 'start', half = 1.22, model = CONTAINER, top = 1.30 }

    local total = math.max(1, P.stages)
    for st = 1, total do
        local tprog = (st - 1) / math.max(1, total - 1)
        local n = math.floor(rr(P.perStageMin, P.perStageMax + 0.999))
        for _ = 1, n do
            local prev = plats[#plats]
            local gap, rise, kind, half, model, top

            if st >= P.beamFrom and rnd() < 0.22 then
                kind, model, top, half = 'beam', BEAM, 0.55, 2.05
                gap, rise = rr(0.6, 1.2), rr(-0.2, 0.3)
            elseif rnd() < 0.5 then
                -- távoli, lapos ugrás
                kind, model, top, half = 'step', CONTAINER, 1.30, 3.0
                gap  = lerp(P.gapStart, P.gapEnd, tprog) * rr(0.92, 1.08)
                rise = rr(-0.5, 0.4)
            else
                -- felfelé ugrás (rövidebb, de emelkedik)
                kind, model, top, half = 'step', CONTAINER, 1.30, 3.0
                gap  = rr(1.5, 2.2)
                rise = lerp(P.riseStart, P.riseEnd, tprog) * rr(0.8, 1.1)
            end

            local turn = lerp(P.turnStart, P.turnEnd, tprog)
            ang = ang + rr(-turn, turn)
            local dx, dy = -math.sin(math.rad(ang)), math.cos(math.rad(ang))
            local dist = prev.half + gap + half
            cx, cy, cz = cx + dx * dist, cy + dy * dist, cz + rise
            plats[#plats + 1] = { x = cx, y = cy, z = cz, h = ang, kind = kind, half = half, model = model, top = top }
        end

        -- checkpoint platform (széles, megbocsátóbb)
        local prev = plats[#plats]
        ang = ang + rr(-6.0, 6.0)
        local dx, dy = -math.sin(math.rad(ang)), math.cos(math.rad(ang))
        local dist = prev.half + 1.8 + 1.22
        cx, cy, cz = cx + dx * dist, cy + dy * dist, cz + rr(-0.2, 0.2)
        plats[#plats + 1] = { x = cx, y = cy, z = cz, h = ang + 90.0, kind = 'cp', half = 1.22, model = CONTAINER, top = 1.30 }
        cps[#cps + 1] = { x = cx, y = cy, z = cz, n = st }
    end
    if cps[#cps] then cps[#cps].finish = true end
    return { plats = plats, cps = cps }
end

local function loadModel(m)
    local h = GetHashKey(m)
    if not IsModelValid(h) then return nil end
    RequestModel(h)
    local t = GetGameTimer()
    while not HasModelLoaded(h) do Wait(0); if GetGameTimer() - t > 6000 then break end end
    return HasModelLoaded(h) and h or nil
end

local function topOf(h, fb)
    if not h then return fb end
    local _, mx = GetModelDimensions(h)
    return (mx and mx.z) or fb
end

local function spawnProps()
    if #objs > 0 then return end
    local cont = loadModel(CONTAINER)
    local beam = loadModel(BEAM)
    local contTop = topOf(cont, 1.30)
    local beamTop = topOf(beam, 0.55)
    local fallback = cont or beam
    local fbTop = (fallback == beam) and beamTop or contTop
    for i, p in ipairs(course.plats) do
        local mh, top = cont, contTop
        if p.model == BEAM then mh, top = beam, beamTop end
        if not mh then mh, top = fallback, fbTop end
        if mh then
            local obj = CreateObject(mh, p.x, p.y, p.z - top, false, false, false)
            SetEntityHeading(obj, p.h)
            FreezeEntityPosition(obj, true)
            SetEntityCollision(obj, true, true)
            SetEntityInvincible(obj, true)
            SetEntityLodDist(obj, 1200)
            objs[#objs + 1] = obj
        end
        if i % 12 == 0 then Wait(0) end
    end
    if cont then SetModelAsNoLongerNeeded(cont) end
    if beam then SetModelAsNoLongerNeeded(beam) end
end

local function clearProps()
    for _, o in ipairs(objs) do if DoesEntityExist(o) then DeleteEntity(o) end end
    objs = {}
end

-- a következő checkpoint felé néző irány
local function headingToNext(fromCp)
    local nxt = course.cps[lastCp + 1]
    if not nxt then return fromCp.h end
    return math.deg(math.atan(-(nxt.x - fromCp.x), (nxt.y - fromCp.y)))
end

local function respawnAtCp()
    local ped = PlayerPedId()
    SetEntityVelocity(ped, 0.0, 0.0, 0.0)
    ClearPedTasksImmediately(ped)
    SetEntityCoordsNoOffset(ped, cpPos.x, cpPos.y, cpPos.z + 1.0, false, false, false)
    SetEntityHeading(ped, cpPos.h)
end

function HP_ParkourActive() return active end

local function enter()
    if active then return end
    if HP_InRound() then Notify('Üldözés / verseny / FFA közben nem lehet parkourba lépni.') return end
    if HP_TuningOpen and HP_TuningOpen() then return end
    if HP_FFALeave then HP_FFALeave() end
    course = course or build()

    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then TaskLeaveVehicle(ped, veh, 16); Wait(250); ped = PlayerPedId() end
    saved = { coords = GetEntityCoords(ped), heading = GetEntityHeading(ped), health = GetEntityHealth(ped) }

    active = true
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    spawnProps()

    lastCp = 0
    local sp = course.plats[1]
    cpPos = { x = sp.x, y = sp.y, z = sp.z, h = headingToNext(sp) }

    ped = PlayerPedId()
    RemoveAllPedWeapons(ped, true)
    SetEntityInvincible(ped, true)          -- esés/összes seb ne öljön meg
    SetEntityCoordsNoOffset(ped, sp.x, sp.y, sp.z + 1.0, false, false, false)
    SetEntityHeading(ped, cpPos.h)
    FreezeEntityPosition(ped, true)         -- amíg a platform collisionje betölt
    RequestCollisionAtCoord(sp.x, sp.y, sp.z)
    Wait(400)
    FreezeEntityPosition(ped, false)
    startAt = GetGameTimer()
    DoScreenFadeIn(300)
    Notify(('~y~Égi Parkour~s~ – %d szakasz. Leesés = vissza az utolsó checkpointhoz. Kilépés: /parkour ki'):format(#course.cps))
end

local function restore(silent)
    if not active then return end
    active = false
    local ped = PlayerPedId()
    DoScreenFadeOut(200)
    while not IsScreenFadedOut() do Wait(0) end
    clearProps()
    SetEntityInvincible(ped, false)
    if saved then
        SetEntityCoordsNoOffset(ped, saved.coords.x, saved.coords.y, saved.coords.z, false, false, false)
        SetEntityHeading(ped, saved.heading)
        SetEntityHealth(ped, math.max(saved.health or 200, 150))
    end
    saved = nil
    DoScreenFadeIn(300)
    if not silent then Notify('Kiléptél az Égi Parkourból.') end
end

-- más rendszer (üldözés/verseny indul) kérésére csendben kilép
function HP_ParkourLeave() if active then restore(true) end end

-- ── fő ciklus: esés-figyelés, checkpointok ──
CreateThread(function()
    while true do
        if not active then
            Wait(500)
        else
            Wait(0)
            local ped = PlayerPedId()
            local pc = GetEntityCoords(ped)

            -- nincs autó / fegyver / támadás
            DisableControlAction(0, 23, true)   -- beszállás
            DisableControlAction(0, 24, true)   -- támadás
            DisableControlAction(0, 25, true)   -- célzás
            if IsPedInAnyVehicle(ped, false) then ClearPedTasksImmediately(ped) end

            -- leesés
            if pc.z < cpPos.z - P.fallBelow then
                PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
                respawnAtCp()
            end

            -- checkpoint elérése
            local cp = course.cps[lastCp + 1]
            if cp then
                local ddx, ddy = pc.x - cp.x, pc.y - cp.y
                if (ddx * ddx + ddy * ddy) < 9.0 and math.abs(pc.z - (cp.z + 1.0)) < 3.5 then
                    lastCp = lastCp + 1
                    cpPos = { x = cp.x, y = cp.y, z = cp.z, h = headingToNext(cp) }
                    TriggerServerEvent('hp:pk:progress', lastCp)
                    if cp.finish then
                        local secs = GetGameTimer() - startAt
                        TriggerServerEvent('hp:pk:finish', secs)
                        PlaySoundFrontend(-1, 'Mission_Pass_Notify', 'DLC_HEISTS_GENERAL_FRONTEND_SOUNDS', true)
                        Notify(('~g~CÉL!~s~ Mind a %d szakasz megvan! Idő: %s'):format(#course.cps, fmt(secs)))
                        restore(true)
                    else
                        PlaySoundFrontend(-1, 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET', true)
                        Notify(('Checkpoint ~g~%d~s~ / %d ✔'):format(lastCp, #course.cps))
                    end
                end
            end
        end
    end
end)

-- ── marker + HUD ──
local function drawTxt(x, y, scale, text)
    SetTextFont(4)
    SetTextScale(scale, scale)
    SetTextColour(255, 255, 255, 220)
    SetTextOutline()
    SetTextCentre(true)
    SetTextEntry('STRING')
    AddTextComponentSubstringPlayerName(HuFix and HuFix(text) or text)
    DrawText(x, y)
end

CreateThread(function()
    while true do
        if active and course then
            Wait(0)
            local cp = course.cps[lastCp + 1]
            if cp then
                local fin = cp.finish
                DrawMarker(1, cp.x, cp.y, cp.z + 1.2, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                    2.2, 2.2, 2.5,
                    fin and 255 or 90, fin and 215 or 230, fin and 90 or 150, 110,
                    false, false, 2, false, nil, nil, false)
            end
            drawTxt(0.5, 0.035, 0.5, ('Égi Parkour   %d / %d   %s'):format(lastCp, #course.cps, fmt(GetGameTimer() - startAt)))
        else
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and active then
        SetEntityInvincible(PlayerPedId(), false)
        clearProps()
    end
end)

RegisterCommand('parkour', function(_, args)
    local sub = (args[1] or ''):lower()
    if sub == 'ki' or sub == 'kilep' or sub == 'kilép' then
        if active then restore() else Notify('Nem vagy a parkourban.') end
    elseif sub == 'top' then
        TriggerServerEvent('hp:pk:top')
    elseif sub == '' or sub == 'be' then
        enter()
    else
        Notify('/parkour – belépés | /parkour ki – kilépés | /parkour top – ranglista')
    end
end, false)

TriggerEvent('chat:addSuggestion', '/parkour', 'Égi Parkour (nagyon nehéz, több tucat szakasz)', { { name = 'ki | top', help = 'üresen = belépés' } })
