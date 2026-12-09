-- Fegyver-arzenál (kliens): owned fegyverek kiosztása, üldözés/verseny alatt tiltás,
-- Ammu-Nation bolt (fegyver + mod + festés vásárlás)

local Arsenal = { weapons = {}, mods = {} }   -- weapons = {key,...}; mods = { key = {comps={..}, tint=idx} }
local shopPeds = {}
local armedState = nil   -- 'armed' | 'disarmed' | 'ffa'
local lastPed = 0
local wasDead = false

-- ───────────── szerver → kliens: arzenál ─────────────
RegisterNetEvent('hp:arsenal:list', function(d)
    if type(d) ~= 'table' then return end
    Arsenal.weapons = d.weapons or {}
    Arsenal.mods = d.mods or {}
    armedState = nil   -- kényszerítsük az újraosztást az új listával
    if refreshInv then refreshInv() end   -- inventory (ha nyitva) mutassa az új fegyvert
end)

-- szerver → kliens: lőszer hozzáadása a nálad lévő fegyverhez (bolt)
RegisterNetEvent('hp:arsenal:addammo', function(hashName, rounds)
    local ped = PlayerPedId()
    local h = GetHashKey(hashName)
    if not HasPedGotWeapon(ped, h, false) then
        GiveWeaponToPed(ped, h, 0, false, false)   -- ha nincs kézben, add oda üresen
    end
    AddAmmoToPed(ped, h, math.floor(rounds or 0))
    if Notify then Notify(('Lőszer: +%d'):format(math.floor(rounds or 0))) end
end)

-- egy lőszercsomag ára (meg kell egyeznie a szerver ammoPackPrice-szal)
local function ammoPrice(wdef)
    if wdef.ammoPrice then return wdef.ammoPrice end
    return math.max(200, math.floor((wdef.price or 2000) * 0.05))
end

local function isOwned(key)
    for _, k in ipairs(Arsenal.weapons) do if k == key then return true end end
    return false
end
local function hasComp(key, comp)
    local m = Arsenal.mods[key]
    if not m then return false end
    for _, c in ipairs(m.comps or {}) do if c == comp then return true end end
    return false
end
local function curTint(key)
    local m = Arsenal.mods[key]
    return (m and m.tint) or 0
end

-- ───────────── fegyverek kiosztása / levétele ─────────────
local function giveLoadout()
    local ped = PlayerPedId()
    RemoveAllPedWeapons(ped, true)
    for _, key in ipairs(Arsenal.weapons) do
        local wdef = Config.Weapons[key]
        if wdef then
            local h = GetHashKey(wdef.hash)
            GiveWeaponToPed(ped, h, wdef.ammo or 100, false, false)
            local m = Arsenal.mods[key]
            if m then
                for _, comp in ipairs(m.comps or {}) do
                    GiveWeaponComponentToPed(ped, h, GetHashKey(comp))
                end
                if (m.tint or 0) > 0 then SetPedWeaponTintIndex(ped, h, m.tint) end
            end
        end
    end
    SetCurrentPedWeapon(ped, GetHashKey('WEAPON_UNARMED'), true)   -- ne húzzon elő magától fegyvert
end

-- más fájlok (loot.lua inventory) lekérhetik a birtokolt fegyvereket
function HP_OwnedWeapons()
    local out = {}
    for _, key in ipairs(Arsenal.weapons) do
        local w = Config.Weapons[key]
        out[#out + 1] = { key = key, label = (w and w.label) or key }
    end
    table.sort(out, function(a, b) return a.label < b.label end)
    return out
end

-- egy birtokolt fegyver kézbe vétele (az inventoryból)
function HP_EquipWeapon(key)
    local w = Config.Weapons[key]
    if not w or not isOwned(key) then return false end
    if HP_FFAActive and HP_FFAActive() then return false, 'ffa' end
    if Config.WeaponDisableInRound and HP_InRound and HP_InRound() then return false, 'round' end
    local ped = PlayerPedId()
    local h = GetHashKey(w.hash)
    if not HasPedGotWeapon(ped, h, false) then
        GiveWeaponToPed(ped, h, w.ammo or 100, false, false)
        local m = Arsenal.mods[key]
        if m then
            for _, comp in ipairs(m.comps or {}) do GiveWeaponComponentToPed(ped, h, GetHashKey(comp)) end
            if (m.tint or 0) > 0 then SetPedWeaponTintIndex(ped, h, m.tint) end
        end
    end
    SetCurrentPedWeapon(ped, h, true)
    return true
end

-- fegyver elrakása (üres kéz) – a kerék tiltva van, ezért ez kell
function HP_HolsterWeapon()
    SetCurrentPedWeapon(PlayerPedId(), GetHashKey('WEAPON_UNARMED'), true)
    return true
end
RegisterCommand('elrak', function() HP_HolsterWeapon() end, false)
RegisterKeyMapping('elrak', 'Hot Pursuit: Fegyver elrakása (üres kéz)', 'keyboard', 'U')

-- a TAB-os alap GTA fegyverkerék letiltva – fegyvereket az inventoryból (I) kezelünk
CreateThread(function()
    while true do
        Wait(0)
        DisableControlAction(0, 37, true)    -- INPUT_SELECT_WEAPON (fegyverkerék / TAB)
    end
end)

CreateThread(function()
    TriggerServerEvent('hp:arsenal:get')
    while true do
        Wait(400)
        local ped = PlayerPedId()
        if ped ~= lastPed then armedState = nil; lastPed = ped end
        local dead = IsEntityDead(ped)
        if wasDead and not dead then armedState = nil end   -- újraéledés → újraosztás
        wasDead = dead

        local mode
        if HP_FFAActive and HP_FFAActive() then
            mode = 'ffa'                                   -- FFA kezeli a fegyvereket, nem nyúlunk bele
        elseif Config.WeaponDisableInRound and HP_InRound and HP_InRound() then
            mode = 'round'                                 -- üldözés/verseny → nincs fegyver
        else
            mode = 'free'
        end

        if mode == 'ffa' then
            armedState = 'ffa'
        elseif mode == 'round' then
            if armedState ~= 'disarmed' then
                RemoveAllPedWeapons(ped, true)
                armedState = 'disarmed'
            end
        else
            if armedState ~= 'armed' and not dead then
                giveLoadout()
                armedState = 'armed'
            end
        end
    end
end)

-- ───────────── Ammu-Nation bolt UI ─────────────
local function openWeaponMods(key)
    local wdef = Config.Weapons[key]
    if not wdef then return end
    local items = { { label = ('%s – modok (egyenleg: %d $)'):format(wdef.label, HP_Money and HP_Money() or 0) } }
    -- lőszervétel (csak lőfegyverre, ütőre/késre nem)
    if (wdef.ammo or 0) > 1 then
        local ap = ammoPrice(wdef)
        items[#items + 1] = {
            label = ('🔫 Lőszer (+%d)'):format(wdef.ammo),
            value = function() return ('%d $'):format(ap) end,
            select = function()
                if (HP_Money and HP_Money() or 0) < ap then
                    return Notify(('Nincs elég pénzed. Ár: %d $'):format(ap))
                end
                TriggerServerEvent('hp:gunshop:buyammo', key)
                MenuClose()
                SetTimeout(350, function() openWeaponMods(key) end)
            end,
        }
    end
    if wdef.mods and #wdef.mods > 0 then
        for _, m in ipairs(wdef.mods) do
            local has = hasComp(key, m.comp)
            items[#items + 1] = {
                label = m.label,
                value = function() return has and 'FENT' or ('%d $'):format(m.price or 0) end,
                select = function()
                    if has then return Notify('Ez a mod már fent van.') end
                    TriggerServerEvent('hp:gunshop:buymod', key, m.comp)
                    MenuClose()
                    SetTimeout(350, function() openWeaponMods(key) end)
                end,
            }
        end
    end
    items[#items + 1] = { label = '— Festés (kinézet) —' }
    for _, t in ipairs(Config.WeaponTints or {}) do
        items[#items + 1] = {
            label = t.label,
            value = function()
                if curTint(key) == t.idx then return 'AKTÍV' end
                return (t.price or 0) > 0 and ('%d $'):format(t.price) or 'ingyen'
            end,
            select = function()
                if curTint(key) == t.idx then return Notify('Ez a festés már rajta van.') end
                TriggerServerEvent('hp:gunshop:tint', key, t.idx)
                MenuClose()
                SetTimeout(350, function() openWeaponMods(key) end)
            end,
        }
    end
    MenuOpen('MODOK', items, function() end)
end

local function openGunShop()
    if HP_InRound and HP_InRound() then return Notify('Kör közben nem elérhető.') end
    local items = { { label = ('Egyenleg: %d $'):format(HP_Money and HP_Money() or 0) } }

    -- vehető fegyverek
    items[#items + 1] = { label = '— Fegyverek —' }
    local keys = {}
    for k, w in pairs(Config.Weapons) do if w.price then keys[#keys + 1] = k end end
    table.sort(keys, function(a, b) return (Config.Weapons[a].price or 0) < (Config.Weapons[b].price or 0) end)
    for _, key in ipairs(keys) do
        local w = Config.Weapons[key]
        local owned = isOwned(key)
        items[#items + 1] = {
            label = w.label,
            value = function() return owned and 'MEGVAN' or ('%d $'):format(w.price or 0) end,
            select = function()
                if owned then return Notify('Ezt a fegyvert már megvetted.') end
                if (HP_Money and HP_Money() or 0) < (w.price or 0) then
                    return Notify(('Nincs elég pénzed. Ár: %d $'):format(w.price or 0))
                end
                TriggerServerEvent('hp:gunshop:buy', key)
                MenuClose()
                SetTimeout(350, openGunShop)
            end,
        }
    end

    -- modok a megvett/megszerzett fegyverekre
    if #Arsenal.weapons > 0 then
        items[#items + 1] = { label = '— Modok / festés (meglévő fegyvereidre) —' }
        local owned = {}
        for _, k in ipairs(Arsenal.weapons) do owned[#owned + 1] = k end
        table.sort(owned, function(a, b) return (Config.Weapons[a] and Config.Weapons[a].label or a) < (Config.Weapons[b] and Config.Weapons[b].label or b) end)
        for _, key in ipairs(owned) do
            local w = Config.Weapons[key]
            if w then
                items[#items + 1] = {
                    label = w.label .. '  ▸',
                    value = function() return 'modok' end,
                    select = function() MenuClose(); openWeaponMods(key) end,
                }
            end
        end
    end

    MenuOpen('AMMU-NATION', items)
end

RegisterCommand('ammu', function() openGunShop() end, false)

-- ───────────── Ammu-Nation eladó NPC-k ─────────────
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

local function spawnShopPed(g)
    local hash = GetHashKey(Config.GunShopPed or 'mp_m_shopkeep_01')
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
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_STAND_IMPATIENT', 0, true)
    if HP_ProtectedPeds then HP_ProtectedPeds[ped] = true end
    return ped
end

CreateThread(function()
    Wait(2000)
    for i, g in ipairs(Config.GunShops or {}) do
        local b = AddBlipForCoord(g.x, g.y, g.z)
        SetBlipSprite(b, 110)       -- Ammu-Nation jel
        SetBlipColour(b, 1)
        SetBlipScale(b, 0.8)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(HuFix(g.name or 'Ammu-Nation'))
        EndTextCommandSetBlipName(b)
        shopPeds[i] = spawnShopPed(g)
    end

    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local p = GetEntityCoords(ped)
        for i, g in ipairs(Config.GunShops or {}) do
            local sp = shopPeds[i]
            if not sp or not DoesEntityExist(sp) then
                shopPeds[i] = spawnShopPed(g)
            elseif not IsPedInAnyVehicle(ped, false) and not MenuIsOpen() then
                local d = #(p - GetEntityCoords(sp))
                if d < 2.5 then
                    sleep = 0
                    BeginTextCommandDisplayHelp('STRING')
                    AddTextComponentSubstringPlayerName(HuFix('~INPUT_CONTEXT~ Ammu-Nation (fegyverbolt)'))
                    EndTextCommandDisplayHelp(0, false, true, -1)
                    if IsControlJustPressed(0, 38) then openGunShop() end
                elseif d < 15.0 then sleep = math.min(sleep, 100) end
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, sp in pairs(shopPeds) do if DoesEntityExist(sp) then DeleteEntity(sp) end end
end)
