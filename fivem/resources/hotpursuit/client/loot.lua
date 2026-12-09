-- Zsákmány & Inventory (kliens): széfek, feltörő minijáték, inventory + bolt UI

local LootData = { money = 0, inv = {}, cd = {}, easy = false }
local sProps, sBlips = {}, {}
local sLocs = {}             -- [i] = aktuális hely indexe (szervertől)
local cracking = nil
local shopPed = nil

-- az i. loot-pont aktuális helye
local function locOf(i)
    local s = Config.Safes[i]
    if not s or not s.locations then return nil end
    return s.locations[sLocs[i] or 1] or s.locations[1]
end

-- az i. loot-pont szint-profilja (lada / szef)
local function profOf(i)
    local s = Config.Safes[i]
    local key = (s and s.level) or Config.CrackLevelDefault
    return Config.CrackLevels[key] or Config.CrackLevels[Config.CrackLevelDefault]
end

-- ───────────── szerver → kliens adat ─────────────
RegisterNetEvent('hp:loot:data', function(d)
    if type(d) ~= 'table' then return end
    LootData.money = d.money or 0
    LootData.inv   = d.inv or {}
    LootData.cd    = d.cd or {}
    LootData.easy  = d.easy and true or false
end)

RegisterNetEvent('hp:loot:locs', function(l)
    for i, v in pairs(l or {}) do
        i = tonumber(i)
        if sLocs[i] ~= v then
            sLocs[i] = v
            if sProps[i] and DoesEntityExist(sProps[i]) then DeleteEntity(sProps[i]) end
            sProps[i] = nil
        end
    end
end)

RegisterNetEvent('hp:loot:denied', function(text) Notify(text) end)

-- más kliens-fájlok (arsenal.lua) lekérhetik az egyenleget
function HP_Money() return LootData.money or 0 end

-- ───────────── feltörő minijáték ─────────────
RegisterNetEvent('hp:loot:crack:go', function(i, easy)
    local prof = profOf(i)
    local ped = PlayerPedId()
    TaskStartScenarioInPlace(ped, 'PROP_HUMAN_BUM_BIN', 0, true)
    local zw = prof.zoneW or 0.12
    local sp = prof.speed or 1.2
    if easy then
        zw = zw * (Config.CrackEasyZoneMult or 1.6)
        sp = sp * (Config.CrackEasySpeedMult or 0.6)
    end
    cracking = {
        i = i, label = prof.label or 'Feltörés', step = 1, steps = prof.steps or 3,
        pos = 0.0, dir = 1, speed = sp, zw = zw, zone = 0.05 + math.random() * (0.9 - zw),
        speedUp = prof.speedUp or 1.28, shrink = prof.shrink or 0.82, origin = GetEntityCoords(ped),
    }
    Notify((easy and 'Feltörés (lockpickkel, könnyebb) – ' or 'Feltörés – ')
        .. (prof.label or '') .. (': SPACE a zöld mezőnél (%d×)!'):format(prof.steps or 3))
end)

RegisterNetEvent('hp:loot:reward', function(d)
    if type(d) ~= 'table' then return end
    PlaySoundFrontend(-1, 'CHECKPOINT_PERFECT', 'HUD_MINI_GAME_SOUNDSET', true)
    if d.weapon then
        Notify(('Fegyver megszerezve: %s! (Szabad világban nálad van.)'):format(d.weapon))
        return
    end
    local parts = { ('+%d $'):format(d.money or 0) }
    for _, it in ipairs(d.items or {}) do parts[#parts + 1] = it.label end
    Notify('Feltörve! Zsákmány: ' .. table.concat(parts, ', '))
end)

local function stopCracking(failed)
    ClearPedTasks(PlayerPedId())
    if failed and cracking then
        TriggerServerEvent('hp:loot:crack:fail', cracking.i)
        Notify('A zár nem engedett. Próbáld újra!')
        PlaySoundFrontend(-1, 'LOSER', 'HUD_AWARDS', true)
    end
    cracking = nil
end

CreateThread(function()
    while true do
        if not cracking then
            Wait(200)
        else
            Wait(0)
            local ped = PlayerPedId()
            DisableControlAction(0, 22, true)  -- ugrás tiltva (SPACE a minijátéké)
            local dt = GetFrameTime()
            local c = cracking
            c.pos = c.pos + c.dir * c.speed * dt
            if c.pos >= 1.0 then c.pos, c.dir = 1.0, -1 elseif c.pos <= 0.0 then c.pos, c.dir = 0.0, 1 end

            local x, y, w, h = 0.5, 0.82, 0.32, 0.028
            DrawRect(x, y, w + 0.006, h + 0.01, 0, 0, 0, 190)
            DrawRect(x - w / 2 + (c.zone + c.zw / 2) * w, y, c.zw * w, h, 60, 220, 110, 230)
            DrawRect(x - w / 2 + c.pos * w, y, 0.004, h + 0.012, 255, 255, 255, 255)
            DrawTxt(0.5, 0.765, 0.45, ('%s feltörése  %d / %d  –  SPACE a zöld mezőnél'):format(c.label or 'Loot', c.step, c.steps), 255, 255, 255, 255, true, 4)

            if IsDisabledControlJustPressed(0, 22) then
                if c.pos >= c.zone and c.pos <= c.zone + c.zw then
                    PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
                    c.step = c.step + 1
                    if c.step > c.steps then
                        local i = c.i
                        stopCracking(false)
                        TriggerServerEvent('hp:loot:crack:done', i)
                    else
                        c.zw = c.zw * (c.shrink or 0.82)
                        c.speed = c.speed * (c.speedUp or 1.28)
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

-- ───────────── inventory UI (/cucc) ─────────────
local function openInventory()
    if HP_InRound() then return Notify('Kör közben nem elérhető.') end
    local items = { { label = ('Egyenleg: %d $'):format(LootData.money) } }
    local any = false
    for key, def in pairs(Config.Items) do
        local count = LootData.inv[key] or 0
        if count > 0 then
            any = true
            local usable = def.use ~= nil
            items[#items + 1] = {
                label = ('%s x%d'):format(def.label, count),
                value = function()
                    if usable then return 'Használ' end
                    return (def.value or 0) > 0 and ('elad: %d $/db'):format(def.value) or '—'
                end,
                select = function()
                    if usable then
                        TriggerServerEvent('hp:loot:use', key)
                    else
                        TriggerServerEvent('hp:loot:sell', key)
                    end
                    MenuClose()
                    SetTimeout(250, function() TriggerServerEvent('hp:loot:data:get'); SetTimeout(120, openInventory) end)
                end,
            }
        end
    end
    if not any then
        items[#items + 1] = { label = '(üres – törj fel egy széfet!)' }
    else
        items[#items + 1] = {
            label = '» Mindent elad',
            select = function()
                TriggerServerEvent('hp:loot:sellall')
                MenuClose()
                SetTimeout(250, function() TriggerServerEvent('hp:loot:data:get'); SetTimeout(120, openInventory) end)
            end,
        }
    end
    MenuOpen('INVENTORY', items)
end

RegisterCommand('cucc', function() openInventory() end, false)
RegisterKeyMapping('cucc', 'Hot Pursuit: Inventory', 'keyboard', 'I')

-- ───────────── bolt UI (OP autók) ─────────────
local function openShop()
    if HP_InRound() then return Notify('Kör közben nem elérhető.') end
    local items = { { label = ('Egyenleg: %d $'):format(LootData.money) } }
    -- rendezett kulcslista ár szerint
    local keys = {}
    for k in pairs(Config.ShopCars) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return (Config.ShopCars[a].price or 0) < (Config.ShopCars[b].price or 0) end)
    for _, key in ipairs(keys) do
        local car = Config.ShopCars[key]
        local owned = HP_Owned and HP_Owned[key]
        items[#items + 1] = {
            label = car.label,
            value = function()
                if owned then return 'MEGVAN' end
                return ('%d $'):format(car.price or 0)
            end,
            select = function()
                if owned then return Notify('Ez az autó már a tiéd (garázs).') end
                if LootData.money < (car.price or 0) then
                    return Notify(('Nincs elég pénzed. Ár: %d $, nálad: %d $'):format(car.price or 0, LootData.money))
                end
                TriggerServerEvent('hp:shop:buy', key)
                MenuClose()
                SetTimeout(350, function() TriggerServerEvent('hp:loot:data:get'); SetTimeout(150, openShop) end)
            end,
        }
    end
    MenuOpen('BOLT – OP AUTÓK', items)
end

RegisterCommand('bolt', function() openShop() end, false)

-- ───────────── bolti NPC ─────────────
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

local function spawnShopPed()
    local g = Config.LootShop
    if not g then return nil end
    local hash = GetHashKey(g.ped)
    RequestModel(hash)
    local t = GetGameTimer()
    while not HasModelLoaded(hash) and GetGameTimer() - t < 10000 do Wait(50) end
    local z = groundZ(g.x, g.y, g.z)
    local ped = CreatePed(4, hash, g.x, g.y, z, g.heading or 0.0, false, false)
    SetModelAsNoLongerNeeded(hash)
    SetEntityAsMissionEntity(ped, true, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    FreezeEntityPosition(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    if HP_ProtectedPeds then HP_ProtectedPeds[ped] = true end
    return ped
end

-- ───────────── induláskor: adat + helyek lekérése, propok, blipek, E-gombok ─────────────
CreateThread(function()
    TriggerServerEvent('hp:loot:data:get')
    TriggerServerEvent('hp:loot:locs:get')
    Wait(2000)

    -- bolt blip + ped
    if Config.LootShop then
        local g = Config.LootShop
        local b = AddBlipForCoord(g.x, g.y, g.z)
        SetBlipSprite(b, 72)      -- autó/bolt jel
        SetBlipColour(b, 5)       -- sárga
        SetBlipScale(b, 0.9)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(HuFix('Bolt: OP autók'))
        EndTextCommandSetBlipName(b)
        shopPed = spawnShopPed()
    end

    -- loot-pont blipek (szint szerint: láda / széf)
    if Config.SafeBlips then
        for i in ipairs(Config.Safes) do
            local l = locOf(i)
            local prof = profOf(i)
            if l and prof then
                local b = AddBlipForCoord(l.x, l.y, l.z)
                SetBlipSprite(b, prof.blipSprite or 500)
                SetBlipColour(b, prof.blipColour or 5)
                SetBlipScale(b, 0.8)
                SetBlipAsShortRange(b, false)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentSubstringPlayerName(HuFix(prof.label or 'Loot'))
                EndTextCommandSetBlipName(b)
                sBlips[i] = b
            end
        end
    end

    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local p = GetEntityCoords(ped)

        -- bolti ped újraspawn + E
        if Config.LootShop then
            if not shopPed or not DoesEntityExist(shopPed) then shopPed = spawnShopPed() end
            if shopPed and DoesEntityExist(shopPed) and not IsPedInAnyVehicle(ped, false) and not MenuIsOpen() then
                local d = #(p - GetEntityCoords(shopPed))
                if d < 2.5 then
                    sleep = 0
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(HuFix('~INPUT_CONTEXT~ Bolt megnyitása (OP autók)'))
                    EndTextCommandDisplayHelp(0, false, true, -1)
                    if IsControlJustPressed(0, 38) then openShop() end
                elseif d < 15.0 then sleep = math.min(sleep, 100) end
            end
        end

        -- loot-pontok: prop + felirat + E (szint szerint)
        for i, s in ipairs(Config.Safes or {}) do
            local l = locOf(i)
            local prof = profOf(i)
            if l and prof then
                local cpos = vector3(l.x, l.y, l.z)
                local d = #(p - cpos)
                if d < 150.0 and (not sProps[i] or not DoesEntityExist(sProps[i])) then
                    local hash = GetHashKey(prof.prop or 'p_v_43_safe_s')
                    RequestModel(hash)
                    local t = GetGameTimer()
                    while not HasModelLoaded(hash) and GetGameTimer() - t < 5000 do Wait(20) end
                    local z = groundZ(l.x, l.y, l.z + 1.0)
                    local obj = CreateObject(hash, l.x, l.y, z, false, false, false)
                    SetEntityHeading(obj, l.heading or 0.0)
                    PlaceObjectOnGroundProperly(obj)
                    FreezeEntityPosition(obj, true)
                    SetEntityInvincible(obj, true)
                    SetModelAsNoLongerNeeded(hash)
                    sProps[i] = obj
                end
                if d < 2.5 and not cracking and not IsPedInAnyVehicle(ped, false) and not MenuIsOpen() then
                    sleep = 0
                    local left = LootData.cd[i] or 0
                    local text
                    if left > 0 then
                        text = ('%s zárva – még %d perc'):format(prof.label or 'Loot', math.ceil(left / 60))
                    elseif HP_InRound() then
                        text = 'Üldözés/verseny közben nem lehet feltörni.'
                    else
                        text = ('~INPUT_CONTEXT~ %s feltörése'):format(prof.label or 'Loot')
                        if IsControlJustPressed(0, 38) then TriggerServerEvent('hp:loot:crack:start', i) end
                    end
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(HuFix(text))
                    EndTextCommandDisplayHelp(0, false, true, -1)
                elseif d < 40.0 then
                    sleep = math.min(sleep, 100)
                end
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, o in pairs(sProps) do if DoesEntityExist(o) then DeleteEntity(o) end end
    if shopPed and DoesEntityExist(shopPed) then DeleteEntity(shopPed) end
    if cracking then ClearPedTasks(PlayerPedId()) end
end)
