-- FFA aréna – kliens oldal
-- belépés/kilépés (a helyed és a fegyvereid visszaállnak), újraéledés, fegyvercsomag-választó,
-- terület határa, kill feed / statisztika / eredménytábla (NUI: html/tuning.html)

local C = Config.FFA
local active = false
local saved = nil          -- { coords, heading, health, armor }
local spawns = {}
local loadout = 'puska'
local protectUntil = 0
local outSince = nil
local myStats = { kills = 0, deaths = 0, streak = 0 }
local endsAt = 0           -- GetGameTimer() szerint
local boardOpen = false
local pickerOpen = false
local dead = false

local WEAPON_NAMES = {
    [GetHashKey('WEAPON_PISTOL')] = 'Pisztoly', [GetHashKey('WEAPON_PISTOL_MK2')] = 'Pisztoly Mk II', [GetHashKey('WEAPON_HEAVYPISTOL')] = 'Nehézpisztoly',
    [GetHashKey('WEAPON_SMG')] = 'SMG', [GetHashKey('WEAPON_CARBINERIFLE')] = 'Gépkarabély', [GetHashKey('WEAPON_PUMPSHOTGUN')] = 'Sörétes',
    [GetHashKey('WEAPON_SNIPERRIFLE')] = 'Mesterlövész', [GetHashKey('WEAPON_UNARMED')] = 'Ököl', [GetHashKey('WEAPON_FALL')] = 'Zuhanás',
    [GetHashKey('WEAPON_RUN_OVER_BY_CAR')] = 'Elütés', [GetHashKey('WEAPON_EXPLOSION')] = 'Robbanás', [GetHashKey('WEAPON_KNIFE')] = 'Kés',
}

local function nui(t, data)
    data = data or {}
    data.action = 'ffa'
    data.type = t
    SendNUIMessage(data)
end

function HP_FFAActive() return active end

local KVP_LOADOUT = 'hp_ffa_loadout'
do
    local l = GetResourceKvpString(KVP_LOADOUT)
    if l and l ~= '' then loadout = l end
end

local function loadoutById(id)
    for _, l in ipairs(C.loadouts) do if l.id == id then return l end end
    return C.loadouts[1]
end

local function giveWeapons()
    local ped = PlayerPedId()
    RemoveAllPedWeapons(ped, true)
    GiveWeaponToPed(ped, GetHashKey(C.sidearm), 250, false, false)
    local l = loadoutById(loadout)
    local main
    for _, w in ipairs(l.weapons) do
        main = GetHashKey(w)
        GiveWeaponToPed(ped, main, 500, false, true)
    end
    if main then SetCurrentPedWeapon(ped, main, true) end
end

local function groundAt(x, y, z)
    RequestCollisionAtCoord(x, y, z)
    local t = GetGameTimer()
    for h = z + 60.0, z - 20.0, -5.0 do
        local ok, gz = GetGroundZFor_3dCoord(x, y, h, false)
        if ok then return gz end
        if GetGameTimer() - t > 1500 then break end
    end
    return z
end

local function pickSpawn()
    if #spawns == 0 then return C.center end
    -- a többi játékostól legtávolabbi pontok közül egy véletlen
    local others = {}
    for _, pl in ipairs(GetActivePlayers()) do
        if pl ~= PlayerId() then others[#others + 1] = GetEntityCoords(GetPlayerPed(pl)) end
    end
    local scored = {}
    for _, s in ipairs(spawns) do
        local v = vector3(s.x, s.y, s.z)
        local near = 9999.0
        for _, o in ipairs(others) do near = math.min(near, #(o - v)) end
        scored[#scored + 1] = { s = s, d = near }
    end
    table.sort(scored, function(a, b) return a.d > b.d end)
    local top = math.max(1, math.ceil(#scored / 2))
    return scored[math.random(1, top)].s
end

local function spawnInArena()
    local s = pickSpawn()
    local ped = PlayerPedId()
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    local z = groundAt(s.x, s.y, s.z)
    if IsEntityDead(ped) or dead then
        NetworkResurrectLocalPlayer(s.x, s.y, z + 0.5, math.random(0, 359) + 0.0, true, false)
        ped = PlayerPedId()
    else
        SetEntityCoordsNoOffset(ped, s.x, s.y, z + 0.5, false, false, false)
        SetEntityHeading(ped, math.random(0, 359) + 0.0)
    end
    dead = false
    ClearPedTasksImmediately(ped)
    ClearPedBloodDamage(ped)
    SetEntityHealth(ped, GetEntityMaxHealth(ped))
    SetPedArmour(ped, C.armor)
    SetCanAttackFriendly(ped, true, false)
    NetworkSetFriendlyFireOption(true)
    giveWeapons()
    protectUntil = GetGameTimer() + C.protectSeconds * 1000
    SetEntityInvincible(ped, true)
    SetEntityAlpha(ped, 160, false)
    outSince = nil
    DoScreenFadeIn(300)
end

-- a spawnmanager halál utáni újraélesztése helyett (main.lua hívja)
function HP_FFARespawn()
    if not active then return false end
    CreateThread(spawnInArena)
    return true
end

local function openPicker()
    pickerOpen = true
    local list = {}
    for _, l in ipairs(C.loadouts) do list[#list + 1] = { id = l.id, label = l.label, desc = l.desc } end
    nui('picker', { list = list, current = loadout })
    SetNuiFocus(true, true)
end

RegisterNUICallback('ffaPick', function(d, cb)
    cb({})
    pickerOpen = false
    SetNuiFocus(false, false)
    if d and d.id then
        loadout = d.id
        SetResourceKvp(KVP_LOADOUT, loadout)
        if active and not IsEntityDead(PlayerPedId()) then giveWeapons() end
    end
end)

-- ── belépés / kilépés ──
RegisterNetEvent('hp:ffa:tryJoin', function()
    if HP_InRound() then Notify('Üldözés vagy verseny közben nem lehet belépni.') return end
    if HP_TuningOpen and HP_TuningOpen() then return end
    TriggerServerEvent('hp:ffa:join')
end)

RegisterNetEvent('hp:ffa:joined', function(d)
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then TaskLeaveVehicle(ped, veh, 16) Wait(300) end
    saved = { coords = GetEntityCoords(ped), heading = GetEntityHeading(ped), health = GetEntityHealth(ped), armor = GetPedArmour(ped) }
    spawns = d.spawns or C.spawns
    myStats = { kills = 0, deaths = 0, streak = 0 }
    active = true
    nui('show', { name = C.name })
    spawnInArena()
    openPicker()
end)

local function restore()
    local ped = PlayerPedId()
    active = false
    boardOpen, pickerOpen = false, false
    SetNuiFocus(false, false)
    nui('hide')
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    if IsEntityDead(ped) and saved then
        NetworkResurrectLocalPlayer(saved.coords.x, saved.coords.y, saved.coords.z, saved.heading, true, false)
        ped = PlayerPedId()
    end
    RemoveAllPedWeapons(ped, true)
    SetEntityInvincible(ped, false)
    ResetEntityAlpha(ped)
    if saved then
        SetEntityCoordsNoOffset(ped, saved.coords.x, saved.coords.y, saved.coords.z, false, false, false)
        SetEntityHeading(ped, saved.heading)
        SetEntityHealth(ped, math.max(saved.health, 150))
        SetPedArmour(ped, saved.armor)
    end
    ClearPedBloodDamage(ped)
    dead = false
    saved = nil
    DoScreenFadeIn(300)
end

RegisterNetEvent('hp:ffa:left', function()
    if not active then return end
    restore()
    Notify('Kiléptél az FFA arénából.')
end)

-- másik rendszer (üldözés / verseny indul) kérésére csendben kilép
function HP_FFALeave()
    if not active then return end
    TriggerServerEvent('hp:ffa:leaveMe')
    restore()
end

RegisterNetEvent('hp:ffa:spawns', function(list) spawns = list or spawns end)

-- ── állapot és értesítések ──
RegisterNetEvent('hp:ffa:state', function(d)
    if not active then return end
    endsAt = GetGameTimer() + math.max(0, d.endsAt or 0) * 1000
    local me = GetPlayerServerId(PlayerId())
    local rank = 0
    for i, p in ipairs(d.board or {}) do
        p.me = p.id == me
        if p.me then myStats = { kills = p.kills, deaths = p.deaths, streak = p.streak }; rank = i end
    end
    nui('state', { board = d.board, goal = d.goal, endsIn = math.max(0, d.endsAt or 0), paused = d.paused,
                   me = myStats, rank = rank, total = #(d.board or {}) })
end)

RegisterNetEvent('hp:ffa:feed', function(d)
    if not active then return end
    if d.weapon then d.weapon = WEAPON_NAMES[d.weapon] or 'Fegyver' end
    nui('feed', d)
end)

RegisterNetEvent('hp:ffa:banner', function(d) if active then nui('banner', d) end end)

RegisterNetEvent('hp:ffa:kill', function(d)
    if not active then return end
    PlaySoundFrontend(-1, d.headshot and 'HEADSHOT' or 'CHECKPOINT_PERFECT', d.headshot and 'MP_MISSION_COUNTDOWN_SOUNDSET' or 'HUD_MINI_GAME_SOUNDSET', true)
    nui('hit', { text = (d.headshot and 'FEJLÖVÉS – ' or '') .. d.victim, streak = d.streak })
end)

RegisterNetEvent('hp:ffa:killedBy', function(d)
    if not active then return end
    local w = d.weapon and (WEAPON_NAMES[d.weapon] or 'Fegyver') or nil
    nui('dead', { killer = d.killer, weapon = w, secs = C.respawnDelay })
end)

RegisterNetEvent('hp:ffa:result', function(d)
    if not active then return end
    local me = GetPlayerServerId(PlayerId())
    for _, p in ipairs(d.board or {}) do p.me = p.id == me end
    nui('result', { board = d.board })
    PlaySoundFrontend(-1, 'Mission_Pass_Notify', 'DLC_HEISTS_GENERAL_FRONTEND_SOUNDS', true)
end)

-- ── fő ciklus ──
CreateThread(function()
    while true do
        if not active then
            Wait(500)
        else
            Wait(0)
            local ped = PlayerPedId()
            local now = GetGameTimer()

            -- védelem vége
            if protectUntil > 0 and now > protectUntil then
                protectUntil = 0
                SetEntityInvincible(ped, false)
                ResetEntityAlpha(ped)
            end
            if protectUntil > 0 and IsPedShooting(ped) then protectUntil = now end   -- aki lő, elveszti a védelmet

            -- halál
            if IsEntityDead(ped) and not dead then
                dead = true
                local src = GetPedSourceOfDeath(ped)
                local killer
                if src ~= 0 and src ~= ped then
                    if IsEntityAVehicle(src) then src = GetPedInVehicleSeat(src, -1) end
                    if src ~= 0 and IsPedAPlayer(src) then
                        killer = GetPlayerServerId(NetworkGetPlayerIndexFromPed(src))
                    end
                end
                local weapon = GetPedCauseOfDeath(ped)
                local ok, bone = GetPedLastDamageBone(ped)
                TriggerServerEvent('hp:ffa:died', killer, weapon, ok and bone == 31086)
            end

            -- TAB = eredménytábla (a fegyverkereket kikapcsoljuk; fegyverváltás egérgörgővel / 1-5 gombokkal)
            DisableControlAction(0, 37, true)
            local tab = IsDisabledControlPressed(0, 37)
            if tab ~= boardOpen then boardOpen = tab; nui(tab and 'board' or 'boardHide') end

            -- F6 = fegyvercsomag
            if IsControlJustPressed(0, 167) and not pickerOpen then openPicker() end

            -- terület határa
            if not dead then
                local p = GetEntityCoords(ped)
                local dx, dy = p.x - C.center.x, p.y - C.center.y
                if math.sqrt(dx * dx + dy * dy) > C.radius then
                    outSince = outSince or now
                    local left = C.leaveSeconds - (now - outSince) / 1000
                    nui('warn', { secs = math.max(0, math.ceil(left)) })
                    if left <= 0 then nui('warn', { secs = -1 }); spawnInArena() end
                elseif outSince then
                    outSince = nil
                    nui('warn', { secs = -1 })
                end
            end

            -- autóba nem lehet beülni
            DisableControlAction(0, 23, true)
            if IsPedInAnyVehicle(ped, false) then ClearPedTasksImmediately(ped) end
        end
    end
end)

-- a terület jelölése a térképen és a földön
CreateThread(function()
    local blip
    while true do
        if active and not blip then
            blip = AddBlipForRadius(C.center.x, C.center.y, C.center.z, C.radius)
            SetBlipColour(blip, 1)
            SetBlipAlpha(blip, 90)
        elseif not active and blip then
            RemoveBlip(blip)
            blip = nil
        end
        Wait(1000)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and active then
        RemoveAllPedWeapons(PlayerPedId(), true)
        SetEntityInvincible(PlayerPedId(), false)
    end
end)

TriggerEvent('chat:addSuggestion', '/ffa', 'FFA aréna (Humane Labs)', { { name = 'kilep | top', help = 'üresen = belépés' } })
TriggerEvent('chat:addSuggestion', '/ffapont', 'Admin: a helyed legyen FFA újraéledési pont')
TriggerEvent('chat:addSuggestion', '/ffapontok', 'Admin: a saját FFA pontok törlése (vissza az alapokra)')
