-- Autós égi parkour – kliens oldal
-- Kocsival, magasan a levegőben. Enyhén lejtő pálya (lefelé ugrások = biztosan átérhetők),
-- széles platformok, checkpointonként visszaállítás eséskor. /autoparkour, /autoparkour ki, /autoparkour top

local P = Config.CarParkour
local active = false
local saved = nil
local course = nil
local objs = {}
local veh = nil
local lastCp = 0
local cpPos = nil
local startAt = 0

local CONTAINER = 'prop_container_01a'

local function lerp(a, b, t) return a + (b - a) * t end
local function fmt(ms) return FormatTime(ms) end

-- ── determinisztikus pályaépítés ──
local function build()
    local plats, cps = {}, {}
    local s = P.seed % 2147483648
    local function rnd() s = (s * 1103515245 + 12345) % 2147483648; return s / 2147483648 end
    local function rr(a, b) return a + (b - a) * rnd() end

    local LEN, WID, TOP = 6.06, 2.44, 1.30
    local function halfAlong(l) return (l * LEN) / 2 end

    local ang = P.firstHeading + 0.0
    local cx, cy, cz = P.base.x, P.base.y, P.base.z

    plats[#plats + 1] = { x = cx, y = cy, z = cz, h = ang, w = 3, l = 2, half = halfAlong(2) }

    local total = math.max(1, P.stages)
    for st = 1, total do
        local tprog = (st - 1) / math.max(1, total - 1)
        local n = math.floor(rr(P.perStageMin, P.perStageMax + 0.999))
        for _ = 1, n do
            local prev = plats[#plats]
            local gap, dz
            -- MINDIG lapos vagy lefelé (soha nem felfelé-fal), hogy autóval átjárható legyen
            if rnd() < 0.7 then
                gap = lerp(P.gapStart, P.gapEnd, tprog) * rr(0.9, 1.1)
                dz  = -lerp(P.dropStart, P.dropEnd, tprog) * rr(0.7, 1.1)
            else
                gap = rr(2.0, 3.2)
                dz  = -rr(0.0, P.dropStart)
            end
            local turn = lerp(P.turnStart, P.turnEnd, tprog)
            ang = ang + rr(-turn, turn)
            local dx, dy = -math.sin(math.rad(ang)), math.cos(math.rad(ang))
            local myhalf = halfAlong(2)
            local dist = prev.half + gap + myhalf
            cx, cy, cz = cx + dx * dist, cy + dy * dist, cz + dz
            plats[#plats + 1] = { x = cx, y = cy, z = cz, h = ang, w = 2, l = 2, half = myhalf }
        end
        -- checkpoint (széles, megbocsátó)
        local prev = plats[#plats]
        ang = ang + rr(-5.0, 5.0)
        local dx, dy = -math.sin(math.rad(ang)), math.cos(math.rad(ang))
        local myhalf = halfAlong(2)
        local dist = prev.half + P.gapStart * 0.8 + myhalf
        cx, cy, cz = cx + dx * dist, cy + dy * dist, cz - rr(0.0, 0.4)
        plats[#plats + 1] = { x = cx, y = cy, z = cz, h = ang, w = 3, l = 2, half = myhalf }
        cps[#cps + 1] = { x = cx, y = cy, z = cz, h = ang, n = st }
    end
    if cps[#cps] then cps[#cps].finish = true end
    return { plats = plats, cps = cps, LEN = LEN, WID = WID, TOP = TOP }
end

local function loadModel(m)
    local h = GetHashKey(m)
    if not IsModelValid(h) then return nil end
    RequestModel(h)
    local t = GetGameTimer()
    while not HasModelLoaded(h) do Wait(0); if GetGameTimer() - t > 6000 then break end end
    return HasModelLoaded(h) and h or nil
end

local function spawnProps()
    if #objs > 0 then return end
    local mh = loadModel(CONTAINER)
    if not mh then return end
    local LEN, WID, TOP = course.LEN, course.WID, course.TOP
    local _, mx = GetModelDimensions(mh)
    if mx and mx.z then TOP = mx.z end      -- pontos konténer-tető magasság
    local cnt = 0
    for _, p in ipairs(course.plats) do
        local ang = p.h
        local dx, dy = -math.sin(math.rad(ang)), math.cos(math.rad(ang))
        local lx, ly = -dy, dx
        for i = 0, p.l - 1 do
            for j = 0, p.w - 1 do
                local oa = (i - (p.l - 1) / 2) * LEN
                local ol = (j - (p.w - 1) / 2) * WID
                local x = p.x + dx * oa + lx * ol
                local y = p.y + dy * oa + ly * ol
                local obj = CreateObject(mh, x, y, p.z - TOP, false, false, false)
                SetEntityHeading(obj, ang)
                FreezeEntityPosition(obj, true)
                SetEntityCollision(obj, true, true)
                SetEntityInvincible(obj, true)
                SetEntityLodDist(obj, 1500)
                objs[#objs + 1] = obj
                cnt = cnt + 1
                if cnt % 10 == 0 then Wait(0) end
            end
        end
    end
    SetModelAsNoLongerNeeded(mh)
end

local function clearProps()
    for _, o in ipairs(objs) do if DoesEntityExist(o) then DeleteEntity(o) end end
    objs = {}
end

local function headingToNext(fromCp)
    local nxt = course.cps[lastCp + 1]
    if not nxt then return fromCp.h end
    return math.deg(math.atan(-(nxt.x - fromCp.x), (nxt.y - fromCp.y)))
end

local function spawnCarAt(p, heading)
    local m = loadModel(P.model) or loadModel('sultan')
    if not m then return end
    veh = CreateVehicle(m, p.x, p.y, p.z + 1.0, heading, false, false)
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleEngineOn(veh, true, true, false)
    SetVehicleHasBeenOwnedByPlayer(veh, true)
    SetModelAsNoLongerNeeded(m)
end

local function resetCarAt(p, heading)
    if not (veh and DoesEntityExist(veh)) then return end
    SetEntityVelocity(veh, 0.0, 0.0, 0.0)
    SetVehicleForwardSpeed(veh, 0.0)
    SetEntityCoordsNoOffset(veh, p.x, p.y, p.z + 1.2, false, false, false)
    SetEntityRotation(veh, 0.0, 0.0, heading, 2, true)
    SetVehicleEngineOn(veh, true, true, false)
    local ped = PlayerPedId()
    if GetVehiclePedIsIn(ped, false) ~= veh then SetPedIntoVehicle(ped, veh, -1) end
end

function HP_CarParkActive() return active end

local function enter()
    if active then return end
    if HP_InRound() then Notify('Üldözés / verseny / FFA / parkour közben nem lehet.') return end
    if HP_TuningOpen and HP_TuningOpen() then return end
    if HP_FFALeave then HP_FFALeave() end
    if HP_ParkourLeave then HP_ParkourLeave() end
    course = course or build()

    local ped = PlayerPedId()
    local cur = GetVehiclePedIsIn(ped, false)
    if cur ~= 0 then TaskLeaveVehicle(ped, cur, 16); Wait(200); ped = PlayerPedId() end
    saved = { coords = GetEntityCoords(ped), heading = GetEntityHeading(ped), health = GetEntityHealth(ped) }

    active = true
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    spawnProps()

    lastCp = 0
    local sp = course.plats[1]
    cpPos = { x = sp.x, y = sp.y, z = sp.z, h = headingToNext(sp) }
    spawnCarAt(sp, cpPos.h)

    ped = PlayerPedId()
    SetEntityInvincible(ped, true)
    if veh and DoesEntityExist(veh) then SetPedIntoVehicle(ped, veh, -1) end
    startAt = GetGameTimer()
    DoScreenFadeIn(300)
    Notify(('~y~Autós égi parkour~s~ – %d szakasz. Leesés = vissza az utolsó checkpointhoz. Kilépés: /autoparkour ki'):format(#course.cps))
end

local function restore(silent)
    if not active then return end
    active = false
    local ped = PlayerPedId()
    DoScreenFadeOut(200)
    while not IsScreenFadedOut() do Wait(0) end
    if veh and DoesEntityExist(veh) then DeleteEntity(veh) end
    veh = nil
    clearProps()
    SetEntityInvincible(ped, false)
    if saved then
        SetEntityCoordsNoOffset(ped, saved.coords.x, saved.coords.y, saved.coords.z, false, false, false)
        SetEntityHeading(ped, saved.heading)
        SetEntityHealth(ped, math.max(saved.health or 200, 150))
    end
    saved = nil
    DoScreenFadeIn(300)
    if not silent then Notify('Kiléptél az autós parkourból.') end
end

function HP_CarParkLeave() if active then restore(true) end end

CreateThread(function()
    while true do
        if not active then
            Wait(500)
        else
            Wait(0)
            local ped = PlayerPedId()
            local inCar = veh and DoesEntityExist(veh) and GetVehiclePedIsIn(ped, false) == veh
            if not inCar and veh and DoesEntityExist(veh) then SetPedIntoVehicle(ped, veh, -1) end
            local ent = inCar and veh or ped
            local pc = GetEntityCoords(ent)

            DisableControlAction(0, 75, true)   -- kiszállás tiltva

            if pc.z < cpPos.z - P.fallBelow then
                PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
                resetCarAt(cpPos, cpPos.h)
            end

            local cp = course.cps[lastCp + 1]
            if cp then
                local ddx, ddy = pc.x - cp.x, pc.y - cp.y
                if (ddx * ddx + ddy * ddy) < 25.0 and math.abs(pc.z - (cp.z + 1.0)) < 4.5 then
                    lastCp = lastCp + 1
                    cpPos = { x = cp.x, y = cp.y, z = cp.z, h = headingToNext(cp) }
                    TriggerServerEvent('hp:pkcar:progress', lastCp)
                    if cp.finish then
                        local secs = GetGameTimer() - startAt
                        TriggerServerEvent('hp:pkcar:finish', secs)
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

local function drawTxt(x, y, scale, text)
    SetTextFont(4); SetTextScale(scale, scale); SetTextColour(255, 255, 255, 220)
    SetTextOutline(); SetTextCentre(true); SetTextEntry('STRING')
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
                DrawMarker(1, cp.x, cp.y, cp.z + 1.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                    4.0, 4.0, 3.0,
                    fin and 255 or 90, fin and 215 or 230, fin and 90 or 150, 110,
                    false, false, 2, false, nil, nil, false)
            end
            drawTxt(0.5, 0.035, 0.5, ('Autós Parkour   %d / %d   %s'):format(lastCp, #course.cps, fmt(GetGameTimer() - startAt)))
        else
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and active then
        if veh and DoesEntityExist(veh) then DeleteEntity(veh) end
        SetEntityInvincible(PlayerPedId(), false)
        clearProps()
    end
end)

RegisterCommand('autoparkour', function(_, args)
    local sub = (args[1] or ''):lower()
    if sub == 'ki' or sub == 'kilep' or sub == 'kilép' then
        if active then restore() else Notify('Nem vagy az autós parkourban.') end
    elseif sub == 'top' then
        TriggerServerEvent('hp:pkcar:top')
    elseif sub == '' or sub == 'be' then
        enter()
    else
        Notify('/autoparkour – belépés | /autoparkour ki – kilépés | /autoparkour top – ranglista')
    end
end, false)

TriggerEvent('chat:addSuggestion', '/autoparkour', 'Autós égi parkour (magasan a levegőben)', { { name = 'ki | top', help = 'üresen = belépés' } })
