-- =====================================================================
--  client/heist.lua – Bankrablás (kliens oldal)
-- =====================================================================
--  Blipek + terminál, fegyveres ŐR és ZSARU NPC-k, riadó-időzítő,
--  crack-lánc az EGYEDI páncélterem-feltörő minijátékkal (forgó tárcsa),
--  menekülő zóna, HUD. A pénzről a szerver dönt (server/heist.lua).

if not (Config.Heist and Config.Heist.enabled) then return end

local HE = Config.Heist

-- ───────────── kis helperek (lokális másolatok) ─────────────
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

local function DrawText3D(x, y, z, text)
    SetDrawOrigin(x, y, z, 0)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextColour(255, 255, 255, 215)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local function help(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, true, -1)
end

local function reqModel(hash)
    RequestModel(hash)
    local t = GetGameTimer()
    while not HasModelLoaded(hash) and GetGameTimer() - t < 5000 do Wait(20) end
    return HasModelLoaded(hash)
end

-- ───────────── EGYEDI páncélterem-feltörő minijáték (forgó tárcsa) ─────────────
-- Nem a régi lockpick! Forgó széf-tárcsa: időzítésre kell lelőni a zöld zónát,
-- több tárcsa (gyorsul + irányt vált + szűkül), limitált hibával.
local vaultCrack = nil
local function endVaultCrack()
    local v = vaultCrack; vaultCrack = nil
    SetNuiFocus(false, false)
    ClearPedTasks(PlayerPedId())
    return v
end
local function vaultBusy() return vaultCrack ~= nil end

local function startVaultCrack(cfg, onDone, onFail)
    if vaultCrack or HP_IsCracking() then return false end
    local ped = PlayerPedId()
    if HP_InRound() or IsEntityDead(ped) then return false end
    vaultCrack = { onDone = onDone, onFail = onFail }
    RequestAnimDict('mini@repair')
    local t = GetGameTimer()
    while not HasAnimDictLoaded('mini@repair') and GetGameTimer() - t < 800 do Wait(10) end
    if HasAnimDictLoaded('mini@repair') then
        TaskPlayAnim(ped, 'mini@repair', 'fixing_a_ped', 4.0, -4.0, -1, 1, 0.0, false, false, false)
    end
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'vault', type = 'start', cfg = {
        dials   = cfg.picks or 2,
        strikes = cfg.tries or 3,
        width   = (cfg.padding or 6) * 3.0,    -- zóna fél-szélesség fokban
        speed   = (cfg.cylSpeed or 3) * 55.0,  -- tárcsa sebesség (fok/mp)
        label   = cfg.label or 'Feltörés',
    }})
    return true
end

RegisterNUICallback('vaultSucceed', function(_, cb)
    cb({}); local v = endVaultCrack()
    PlaySoundFrontend(-1, 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET', true)
    if v and v.onDone then v.onDone() end
end)
RegisterNUICallback('vaultFail', function(_, cb)
    cb({}); local v = endVaultCrack()
    PlaySoundFrontend(-1, 'LOSER', 'HUD_AWARDS', true)
    if v and v.onFail then v.onFail(true) end
end)
RegisterNUICallback('vaultClose', function(_, cb)
    cb({}); local v = endVaultCrack()
    if v and v.onFail then v.onFail(false) end
end)

-- ───────────── bank blipek + terminálok ─────────────
local bankStates = {}   -- key → { cdLeft, repReq, potNow, busy }

CreateThread(function()
    for _, b in ipairs(HE.banks) do
        local bl = AddBlipForCoord(b.terminal.x, b.terminal.y, b.terminal.z)
        SetBlipSprite(bl, (b.blip and b.blip.sprite) or 108)
        SetBlipColour(bl, (b.blip and b.blip.colour) or 2)
        SetBlipScale(bl, (b.blip and b.blip.scale) or 0.9)
        SetBlipAsShortRange(bl, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(HuFix(b.label))
        EndTextCommandSetBlipName(bl)
    end
    -- állapotok lekérése a szervertől (blip/HUD nyitva-e)
    Wait(1500)
    TriggerServerEvent('hp:heist:states:get')
end)

RegisterNetEvent('hp:heist:states', function(states)
    if type(states) == 'table' then bankStates = states end
end)

-- ───────────── aktív rablás állapota ─────────────
local H = nil   -- { bank, deposits={}, vault={}, guards={}, cops={}, endTime, phase, pending, cracked, total, escapeSent }

local function cleanupHeist()
    if not H then return end
    if vaultBusy() then SendNUIMessage({ action = 'vault', type = 'stop' }); endVaultCrack() end
    for _, p in ipairs(H.guards or {}) do
        if HP_ProtectedPeds then HP_ProtectedPeds[p] = nil end
        if DoesEntityExist(p) then SetEntityAsMissionEntity(p, true, true); DeleteEntity(p) end
    end
    for _, p in ipairs(H.cops or {}) do
        if HP_ProtectedPeds then HP_ProtectedPeds[p] = nil end
        if DoesEntityExist(p) then SetEntityAsMissionEntity(p, true, true); DeleteEntity(p) end
    end
    if H.escapeBlip then RemoveBlip(H.escapeBlip) end
    if H.areaBlip then RemoveBlip(H.areaBlip) end
    SendNUIMessage({ action = 'heist', type = 'hide' })
    H = nil
end

-- fegyveres NPC létrehozása (őr / zsaru)
local function spawnCombatPed(model, x, y, z, heading, weapon, acc, hp, armour, enemyToPlayer)
    local hash = GetHashKey(model)
    if not reqModel(hash) then return nil end
    local gz = groundZ(x, y, z)
    local ped = CreatePed(4, hash, x, y, gz, heading or 0.0, true, true)
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(ped) then return nil end
    SetEntityAsMissionEntity(ped, true, true)
    -- FONTOS: különben a hotpursuit NPC-takarítója (Config.NoNPCs) azonnal törli!
    if HP_ProtectedPeds then HP_ProtectedPeds[ped] = true end
    if hp and hp > 0 then SetEntityMaxHealth(ped, hp); SetEntityHealth(ped, hp) end
    if armour and armour > 0 then SetPedArmour(ped, armour) end
    GiveWeaponToPed(ped, GetHashKey(weapon or 'WEAPON_PISTOL'), 999, false, true)
    SetPedAccuracy(ped, acc or 25)
    SetPedDropsWeaponsWhenDead(ped, false)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCombatAttributes(ped, 46, true)   -- bátor, nem menekül
    SetPedCombatAttributes(ped, 5, true)    -- mindig harcol
    SetPedCombatAttributes(ped, 0, true)    -- használhat fedezéket
    SetPedCombatRange(ped, 2)
    SetPedCombatMovement(ped, 2)            -- offenzív
    SetPedKeepTask(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, false)
    if enemyToPlayer then
        TaskCombatPed(ped, PlayerPedId(), 0, 16)
    end
    return ped
end

-- ───────────── rablás indul (szervertől) ─────────────
RegisterNetEvent('hp:heist:begin', function(info)
    if H then return end
    local bank = nil
    for _, b in ipairs(HE.banks) do if b.key == info.key then bank = b break end end
    if not bank then return end

    H = {
        bank = bank, phase = 'guards', pending = 0,
        cracked = 0, total = (bank.deposits and (bank.deposits.points and #bank.deposits.points or bank.deposits.count) or 0) + 1,
        endTime = GetGameTimer() + (info.deadline or 240) * 1000,
        guards = {}, cops = {}, deposits = {}, vault = { done = false },
        escapeSent = false, guardsAlive = 0,
    }

    -- SZÉFEK: ha vannak explicit pontok, azokat használjuk; különben körben a center körül
    local d = bank.deposits
    if d and d.points and #d.points > 0 then
        for i, p in ipairs(d.points) do
            H.deposits[i] = { x = p.x, y = p.y, z = p.z, done = false, busy = false }
        end
    elseif d and d.count and d.count > 0 then
        for i = 1, d.count do
            local ang = (i - 1) * (2.0 * math.pi / d.count)
            H.deposits[i] = {
                x = d.center.x + math.cos(ang) * (d.radius or 2.0),
                y = d.center.y + math.sin(ang) * (d.radius or 2.0),
                z = d.center.z, done = false, busy = false,
            }
        end
    end
    H.vault.x, H.vault.y, H.vault.z = bank.vault.x, bank.vault.y, bank.vault.z

    -- menekülő pont blip
    H.escapeBlip = AddBlipForCoord(bank.escape.x, bank.escape.y, bank.escape.z)
    SetBlipSprite(H.escapeBlip, 38)
    SetBlipColour(H.escapeBlip, 2)
    SetBlipScale(H.escapeBlip, 0.8)
    SetBlipAsShortRange(H.escapeBlip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(HuFix('Menekülő pont'))
    EndTextCommandSetBlipName(H.escapeBlip)

    -- ŐRÖK spawn
    CreateThread(function()
        local g = bank.guards
        if g and g.count and g.count > 0 then
            for i = 1, g.count do
                local ang = (i - 1) * (2.0 * math.pi / g.count)
                local px = g.center.x + math.cos(ang) * (g.radius or 3.0)
                local py = g.center.y + math.sin(ang) * (g.radius or 3.0)
                local ped = spawnCombatPed(g.model, px, py, g.center.z, 0.0, g.weapon, g.accuracy, g.health, g.armour, true)
                if ped then H.guards[#H.guards + 1] = ped end
                Wait(0)
            end
        end
        H.guardsAlive = #H.guards
    end)

    -- ZSARU HULLÁMOK (riadó után)
    local c = bank.cops
    if c and c.waves and c.waves > 0 then
        CreateThread(function()
            Wait((c.firstWaveSec or 60) * 1000)
            for w = 1, c.waves do
                if not H then return end
                Notify(HuFix(('🚨 Zsaru egység érkezik! (%d/%d hullám)'):format(w, c.waves)))
                for i = 1, (c.perWave or 2) do
                    if not H then return end
                    -- a bank bejárata köré, kicsit távolabb
                    local ox = (math.random() - 0.5) * 14.0
                    local oy = (math.random() - 0.5) * 14.0
                    local ped = spawnCombatPed(c.model, bank.terminal.x + ox, bank.terminal.y + oy, bank.terminal.z,
                        0.0, c.weapon, c.accuracy, c.health, c.armour, true)
                    if ped then H.cops[#H.cops + 1] = ped end
                    Wait(300)
                end
                Wait((c.waveGapSec or 60) * 1000)
            end
        end)
    end

    SendNUIMessage({ action = 'heist', type = 'show', data = {
        label = bank.label, pending = 0, cracked = 0, total = H.total,
        phase = 'guards', timeLeft = info.deadline or 240,
    }})
    Notify(HuFix('Likvidáld az őröket, aztán törd fel a széfeket!'))
    PlaySoundFrontend(-1, 'TIMER_STOP', 'HUD_MINI_GAME_SOUNDSET', true)
end)

-- ───────────── szerver: egység feltörve ─────────────
RegisterNetEvent('hp:heist:progress', function(p)
    if not H then return end
    H.pending = p.pending or H.pending
    H.cracked = p.crackedCount or H.cracked
    PlaySoundFrontend(-1, 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET', true)
    H.phase = 'escape'  -- mostantól menekülhetsz
    -- Az ELSŐ feltörésnél jelöljük ki a menekülőpontot: GPS-útvonal + figyelmeztetés
    if not H.escapePrompted then
        H.escapePrompted = true
        if H.escapeBlip then
            SetBlipRoute(H.escapeBlip, true)
            SetBlipRouteColour(H.escapeBlip, 2)
            SetBlipFlashes(H.escapeBlip, true)
        end
        Notify(HuFix(('💰 Zsákmány a zsákban! MENEKÜLJ a zöld ponthoz (kint a térképen, GPS mutatja). Függőben: %d $'):format(H.pending or 0)))
        PlaySoundFrontend(-1, 'WAYPOINT_SET', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
    end
end)

-- ───────────── szerver: vége (siker / bukás) ─────────────
RegisterNetEvent('hp:heist:done', function(r)
    if r and r.success then
        Notify(HuFix(('💰 SIKER! Kifizetés: %d $ · +%d hírnév (%s)'):format(r.payout or 0, r.rep or 0, r.repTier or '')))
        PlaySoundFrontend(-1, 'MEDAL_BRONZE', 'HUD_MINI_GAME_SOUNDSET', true)
    else
        local why = r and r.reason or 'abort'
        if why == 'timeout' then Notify(HuFix('⏱ Lejárt a riadó – a meló bukott, a zsákmány odaveszett.'))
        else Notify(HuFix('❌ A rablás megszakadt – a függő zsákmány odaveszett.')) end
        PlaySoundFrontend(-1, 'LOSER', 'HUD_AWARDS', true)
    end
    cleanupHeist()
end)

-- ───────────── terminál-interakció (indítás) ─────────────
CreateThread(function()
    while true do
        local sleep = 800
        if not H and not HP_InRound() then
            local ped = PlayerPedId()
            local pc = GetEntityCoords(ped)
            for _, b in ipairs(HE.banks) do
                local dist = #(pc - vector3(b.terminal.x, b.terminal.y, b.terminal.z))
                if dist < 12.0 then
                    sleep = 0
                    DrawMarker(1, b.terminal.x, b.terminal.y, b.terminal.z - 0.95, 0,0,0, 0,0,0, 0.8,0.8,0.5,
                        0, 150, 220, 120, false, false, 2, false, nil, nil, false)
                    if dist < 1.6 then
                        local st = bankStates[b.key] or {}
                        if st.busy then
                            help(HuFix('Ezt a bankot épp rabolják.'))
                        elseif (st.cdLeft or 0) > 0 then
                            help(HuFix(('A bank zárva – kassza feltöltődik: %d:%02d'):format((st.cdLeft or 0)//60, (st.cdLeft or 0)%60)))
                        else
                            help(HuFix(('~INPUT_CONTEXT~ Bankrablás: %s (kell %d hírnév)'):format(b.label, b.repReq or 0)))
                            if IsControlJustReleased(0, 38) then
                                TriggerServerEvent('hp:heist:start', b.key)
                                Wait(800)
                                TriggerServerEvent('hp:heist:states:get')
                            end
                        end
                    end
                    break
                end
            end
        end
        Wait(sleep)
    end
end)

-- ───────────── aktív rablás fő hurok (markerek, crack, menekülés) ─────────────
local function nearbyTeam(ex, ey, ez)
    local cnt = 0
    local me = PlayerPedId()
    for _, pl in ipairs(GetActivePlayers()) do
        local pped = GetPlayerPed(pl)
        if pped ~= me and DoesEntityExist(pped) then
            if #(GetEntityCoords(pped) - vector3(ex, ey, ez)) <= (HE.escapeRadius or 30.0) then
                cnt = cnt + 1
            end
        end
    end
    return cnt
end

CreateThread(function()
    while true do
        local sleep = 500
        if H then
            sleep = 0
            local ped = PlayerPedId()
            local pc = GetEntityCoords(ped)
            local bank = H.bank
            local canCrack = (H.guardsAlive <= 0)

            -- SZÉFEK markerei + interakció (csak ha az őrök halottak)
            for i, dp in ipairs(H.deposits) do
                if not dp.done then
                    local r = canCrack and 200 or 90
                    local g = canCrack and 170 or 90
                    DrawMarker(1, dp.x, dp.y, dp.z - 0.95, 0,0,0, 0,0,0, 0.7,0.7,0.5, r, g, 60, 120, false, false, 2, false, nil, nil, false)
                    local dist = #(pc - vector3(dp.x, dp.y, dp.z))
                    if dist < 1.5 and not HP_IsCracking() and not vaultBusy() then
                        if not canCrack then
                            help(HuFix('Előbb likvidáld az összes őrt!'))
                        else
                            help(HuFix('~INPUT_CONTEXT~ Széf feltörése'))
                            if IsControlJustReleased(0, 38) then
                                local cfg = bank.deposits.crack
                                local idx = i
                                startVaultCrack(cfg, function()
                                    if H and H.deposits[idx] then H.deposits[idx].done = true end
                                    TriggerServerEvent('hp:heist:crack', { dep = idx })
                                end, function(broke)
                                    if broke then Notify(HuFix('Bezárt a tárcsa – túl sok hiba. Próbáld újra!')) end
                                end)
                            end
                        end
                    end
                end
            end

            -- PÁNCÉLTEREM
            if not H.vault.done then
                local r = canCrack and 230 or 90
                DrawMarker(1, H.vault.x, H.vault.y, H.vault.z - 0.95, 0,0,0, 0,0,0, 0.9,0.9,0.6, r, 150, 20, 140, false, false, 2, false, nil, nil, false)
                local dist = #(pc - vector3(H.vault.x, H.vault.y, H.vault.z))
                if dist < 1.7 and not HP_IsCracking() and not vaultBusy() then
                    if not canCrack then
                        help(HuFix('A páncélterem az őrök likvidálása után törhető!'))
                    else
                        help(HuFix('~INPUT_CONTEXT~ Páncélterem feltörése'))
                        if IsControlJustReleased(0, 38) then
                            startVaultCrack(bank.vault.crack, function()
                                if H then H.vault.done = true end
                                TriggerServerEvent('hp:heist:crack', 'vault')
                            end, function(broke)
                                if broke then Notify(HuFix('Bezárt a páncélterem – túl sok hiba. Próbáld újra!')) end
                            end)
                        end
                    end
                end
            end

            -- MENEKÜLÉS: ha van függő zsákmány és a zónában vagy
            if H.pending > 0 and not H.escapeSent then
                local ex, ey, ez = bank.escape.x, bank.escape.y, bank.escape.z
                local ed = #(pc - vector3(ex, ey, ez))
                if ed < 40.0 then
                    DrawMarker(1, ex, ey, ez - 0.95, 0,0,0, 0,0,0, (HE.escapeRadius or 30.0)*0.5, (HE.escapeRadius or 30.0)*0.5, 1.0, 40, 220, 80, 90, false, false, 2, false, nil, nil, false)
                end
                if ed <= (HE.escapeRadius or 30.0) then
                    H.escapeSent = true
                    TriggerServerEvent('hp:heist:escape', nearbyTeam(ex, ey, ez))
                end
            end

            -- halál → megszakítás
            if IsEntityDead(ped) or HP_InRound() then
                TriggerServerEvent('hp:heist:abort', IsEntityDead(ped) and 'dead' or 'round')
                cleanupHeist()
            end
        end
        Wait(sleep)
    end
end)

-- ───────────── lassú hurok: őr-szám, HUD, határidő ─────────────
CreateThread(function()
    while true do
        Wait(500)
        if H then
            -- élő őrök számolása
            local alive = 0
            for _, p in ipairs(H.guards) do
                if DoesEntityExist(p) and not IsPedDeadOrDying(p, true) then alive = alive + 1 end
            end
            local prev = H.guardsAlive
            H.guardsAlive = alive
            if prev > 0 and alive == 0 then
                Notify(HuFix('✅ Az őrök likvidálva – törd fel a széfeket és a páncéltermet!'))
                PlaySoundFrontend(-1, 'CHECKPOINT_UNDER_THE_BRIDGE', 'HUD_MINI_GAME_SOUNDSET', true)
            end

            local tl = math.max(0, math.floor((H.endTime - GetGameTimer()) / 1000))
            local phase = (alive > 0) and 'guards' or (H.pending > 0 and 'escape' or 'crack')
            SendNUIMessage({ action = 'heist', type = 'update', data = {
                label = H.bank.label, pending = H.pending,
                cracked = H.cracked, total = H.total,
                guardsAlive = alive, timeLeft = tl, phase = phase,
            }})
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and H then cleanupHeist() end
end)
