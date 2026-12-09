-- Zsákmány & Inventory (kliens): széfek, feltörő minijáték, inventory + bolt UI

local LootData = { money = 0, inv = {}, cd = {}, easy = false }
local sProps, sBlips = {}, {}
local sLocs = {}             -- [i] = aktuális hely indexe (szervertől)
local cracking = nil
local shopPed = nil
local refreshInv            -- előre deklarálva (a NUI frissítéshez; lentebb kap értéket)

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
    if refreshInv then refreshInv() end   -- ha nyitva a NUI, élőben frissül
end)

-- vásárlás után az OP-autó „MEGVAN” állapota a HP_Owned-ból jön → frissítsük a boltot is
AddEventHandler('hp:owned:all', function()
    if refreshInv then SetTimeout(50, refreshInv) end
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

-- ───────────── feltörő minijáték (lockpick NUI) ─────────────
local lpDict, lpAnim = 'mini@repair', 'fixing_a_ped'   -- térdeplő „szerelő” loop

local function startCrackAnim()
    local ped = PlayerPedId()
    RequestAnimDict(lpDict)
    local t = GetGameTimer()
    while not HasAnimDictLoaded(lpDict) and GetGameTimer() - t < 1000 do Wait(10) end
    if HasAnimDictLoaded(lpDict) then
        TaskPlayAnim(ped, lpDict, lpAnim, 4.0, -4.0, -1, 1, 0.0, false, false, false)
    end
end

-- robosztus leállítás: SOHA ne ragadjon animba (ez volt a régi scenario baja)
local function stopCrackAnim()
    local ped = PlayerPedId()
    ClearPedTasks(ped)
    ClearPedSecondaryTask(ped)
    if HasAnimDictLoaded(lpDict) then RemoveAnimDict(lpDict) end
end

-- a lockpick lezárása egy helyen (fókusz + anim + állapot)
local function endCrack()
    local i = cracking and cracking.i
    cracking = nil
    SetNuiFocus(false, false)
    stopCrackAnim()
    return i
end

RegisterNetEvent('hp:loot:crack:go', function(i, easy)
    local prof = profOf(i)
    if not prof then return end
    local ped = PlayerPedId()
    local tries   = prof.tries or 4
    local padding = prof.padding or 5
    local dmg     = prof.pinDamage or 20
    if easy then
        tries   = tries + (Config.CrackEasyTriesAdd or 1)
        padding = padding + (Config.CrackEasyPadAdd or 5)
        dmg     = dmg * (Config.CrackEasyDamageMult or 0.6)
    end
    cracking = { i = i, origin = GetEntityCoords(ped) }
    startCrackAnim()
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'lp', type = 'start', cfg = {
        picks   = prof.picks or 1,
        tries   = math.floor(tries + 0.5),
        padding = padding,
        maxDist = prof.maxDist or 45,
        pinDamage = dmg,
        cylSpeed  = prof.cylSpeed or 3,
        label   = (easy and 'Lockpick · ' or '') .. (prof.label or 'Feltörés'),
    }})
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

-- NUI visszahívások a lockpick minijátékból
RegisterNUICallback('lpSucceed', function(_, cb)
    cb({})
    local i = endCrack()
    if i then TriggerServerEvent('hp:loot:crack:done', i) end
end)
RegisterNUICallback('lpFailed', function(_, cb)
    cb({})
    local i = endCrack()
    if i then
        TriggerServerEvent('hp:loot:crack:fail', i)
        Notify('Eltörtek a lockpickek. Próbáld újra!')
        PlaySoundFrontend(-1, 'LOSER', 'HUD_AWARDS', true)
    end
end)
RegisterNUICallback('lpClose', function(_, cb)
    cb({})
    local i = endCrack()
    if i then TriggerServerEvent('hp:loot:crack:fail', i) end
end)

-- biztonsági figyelő: ha feltörés közben kör indul vagy meghalsz, lezárjuk a minijátékot
CreateThread(function()
    while true do
        Wait(500)
        if cracking and (HP_InRound() or IsEntityDead(PlayerPedId())) then
            local i = endCrack()
            SendNUIMessage({ action = 'lp', type = 'stop' })
            if i then TriggerServerEvent('hp:loot:crack:fail', i) end
        end
    end
end)

-- ───────────── inventory + bolt UI (NUI) ─────────────
local invOpen = false
local invTab = 'items'

-- NUI-nak szánt adatcsomag (pénz, tárgyak, OP autók)
local function buildInvPayload()
    local items = {}
    -- rendezett tárgylista érték szerint (lockpick a végére)
    local keys = {}
    for k in pairs(Config.Items) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b)
        local da, db = Config.Items[a], Config.Items[b]
        local ua, ub = da.use and 1 or 0, db.use and 1 or 0
        if ua ~= ub then return ua < ub end
        return (da.value or 0) > (db.value or 0)
    end)
    for _, key in ipairs(keys) do
        local def = Config.Items[key]
        items[#items + 1] = {
            key = key, label = def.label, emoji = def.emoji,
            value = def.value or 0, use = def.use ~= nil,
            count = LootData.inv[key] or 0,
        }
    end
    -- OP autók ár szerint
    local cars = {}
    local ck = {}
    for k in pairs(Config.ShopCars) do ck[#ck + 1] = k end
    table.sort(ck, function(a, b) return (Config.ShopCars[a].price or 0) < (Config.ShopCars[b].price or 0) end)
    for _, key in ipairs(ck) do
        local car = Config.ShopCars[key]
        cars[#cars + 1] = {
            key = key, label = car.label, price = car.price or 0,
            owned = (HP_Owned and HP_Owned[key]) and true or false,
        }
    end
    return { money = LootData.money or 0, items = items, cars = cars }
end

function refreshInv()
    if not invOpen then return end
    local p = buildInvPayload()
    p.action = 'inv'; p.type = 'data'
    SendNUIMessage(p)
end

local function openInv(tab)
    if HP_InRound() then return Notify('Kör közben nem elérhető.') end
    if (HP_TuningOpen and HP_TuningOpen()) or (MenuIsOpen and MenuIsOpen()) then return end
    invOpen = true
    invTab = tab or 'items'
    local p = buildInvPayload()
    p.action = 'inv'; p.type = 'open'; p.tab = invTab
    SendNUIMessage(p)
    SetNuiFocus(true, true)
    -- biztos, ami biztos: friss adat a szervertől
    TriggerServerEvent('hp:loot:data:get')
end

local function closeInv()
    if not invOpen then return end
    invOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'inv', type = 'close' })
end

RegisterCommand('cucc', function() if invOpen then closeInv() else openInv('items') end end, false)
RegisterKeyMapping('cucc', 'Hot Pursuit: Zsebek / inventory', 'keyboard', 'I')
RegisterCommand('bolt', function() if invOpen then closeInv() else openInv('shop') end end, false)

-- NUI visszahívások
RegisterNUICallback('invClose', function(_, cb) cb({}) closeInv() end)
RegisterNUICallback('invSell', function(d, cb) cb({}) if d and d.key then TriggerServerEvent('hp:loot:sell', d.key) end end)
RegisterNUICallback('invSellAll', function(_, cb) cb({}) TriggerServerEvent('hp:loot:sellall') end)
RegisterNUICallback('invUse', function(d, cb) cb({}) if d and d.key then TriggerServerEvent('hp:loot:use', d.key) end end)
RegisterNUICallback('invBuy', function(d, cb)
    cb({})
    if not (d and d.key) then return end
    local car = Config.ShopCars[d.key]
    if not car then return end
    if HP_Owned and HP_Owned[d.key] then return Notify('Ez az autó már a tiéd (garázs).') end
    if (LootData.money or 0) < (car.price or 0) then
        return Notify(('Nincs elég pénzed. Ár: %d $, nálad: %d $'):format(car.price or 0, LootData.money or 0))
    end
    TriggerServerEvent('hp:shop:buy', d.key)
end)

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
                    if IsControlJustPressed(0, 38) then openInv('shop') end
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
