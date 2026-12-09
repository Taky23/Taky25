-- Fegyver-arzenál (szerver): perzisztens fegyverek + Ammu-Nation vásárlás (fegyver/mod/festés)
--   KVP, license alapján:
--     arsenal:<lic> = { weaponKey, ... }
--     wmods:<lic>   = { weaponKey = { comps = { compName, ... }, tint = idx } }

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 255, 190, 0 }, args = { 'Hot Pursuit', text } })
end

-- pénz (ugyanaz a KVP-kulcs, mint a loot rendszerben)
local function getMoney(lic) return GetResourceKvpInt('money:' .. lic) or 0 end
local function setMoney(lic, n)
    if n < 0 then n = 0 end
    if n > 2000000000 then n = 2000000000 end
    SetResourceKvpInt('money:' .. lic, math.floor(n))
end

-- ───────────── arzenál (fegyverek) ─────────────
local function arsenalList(lic)
    local raw = GetResourceKvpString('arsenal:' .. lic)
    if not raw or raw == '' then return {} end
    local ok, d = pcall(json.decode, raw)
    return (ok and type(d) == 'table') and d or {}
end
local function owns(lic, key)
    for _, k in ipairs(arsenalList(lic)) do if k == key then return true end end
    return false
end
local function saveArsenal(lic, list) SetResourceKvp('arsenal:' .. lic, json.encode(list)) end

-- ───────────── modok / festés ─────────────
local function modsAll(lic)
    local raw = GetResourceKvpString('wmods:' .. lic)
    if not raw or raw == '' then return {} end
    local ok, d = pcall(json.decode, raw)
    return (ok and type(d) == 'table') and d or {}
end
local function saveMods(lic, m) SetResourceKvp('wmods:' .. lic, json.encode(m)) end

-- adatcsomag a kliensnek (owned fegyverek + modok)
local function sendArsenal(src)
    local lic = HP_License(src)
    if not lic then return end
    TriggerClientEvent('hp:arsenal:list', src, {
        weapons = arsenalList(lic),
        mods = modsAll(lic),
    })
end

RegisterNetEvent('hp:arsenal:get', function() sendArsenal(source) end)

-- GLOBÁLIS: a loot-rendszer (fegyver-stash) ezt hívja, amikor fegyvert adsz
function HP_ArsenalAdd(src, key)
    local lic = HP_License(src)
    local wdef = Config.Weapons and Config.Weapons[key]
    if not lic or not wdef then return end
    local list = arsenalList(lic)
    for _, k in ipairs(list) do if k == key then
        sendArsenal(src)   -- már megvan, csak frissítsünk
        return
    end end
    list[#list + 1] = key
    saveArsenal(lic, list)
    sendArsenal(src)
end

-- ───────────── Ammu-Nation: fegyver vásárlás ─────────────
local function deny(src, text) TriggerClientEvent('hp:loot:denied', src, text) end

RegisterNetEvent('hp:gunshop:buy', function(key)
    local src = source
    local lic = HP_License(src)
    local wdef = key and Config.Weapons[key]
    if not lic or not wdef then return end
    if not wdef.price then return deny(src, 'Ez a fegyver nem vehető meg (csak loottal).') end
    if owns(lic, key) then return deny(src, 'Ez a fegyver már a tiéd.') end
    local money = getMoney(lic)
    if money < wdef.price then
        return deny(src, ('Nincs elég pénzed. Ár: %d $, nálad: %d $'):format(wdef.price, money))
    end
    setMoney(lic, money - wdef.price)
    local list = arsenalList(lic)
    list[#list + 1] = key
    saveArsenal(lic, list)
    msg(src, ('Megvetted: %s (-%d $). A szabad világban nálad van. 🔫'):format(wdef.label, wdef.price))
    sendArsenal(src)
    if HP_SendLootData then HP_SendLootData(src) end
end)

-- ───────────── mod (kiegészítő) vásárlás ─────────────
RegisterNetEvent('hp:gunshop:buymod', function(key, comp)
    local src = source
    local lic = HP_License(src)
    local wdef = key and Config.Weapons[key]
    if not lic or not wdef or not comp then return end
    if not owns(lic, key) then return deny(src, 'Előbb vedd meg / szerezd meg a fegyvert.') end
    -- a mod keresése a fegyver mod-listájában
    local mod
    for _, m in ipairs(wdef.mods or {}) do if m.comp == comp then mod = m break end end
    if not mod then return deny(src, 'Ismeretlen mod.') end
    local m = modsAll(lic)
    m[key] = m[key] or { comps = {}, tint = 0 }
    for _, c in ipairs(m[key].comps) do if c == comp then return deny(src, 'Ez a mod már fent van.') end end
    local money = getMoney(lic)
    if money < (mod.price or 0) then
        return deny(src, ('Nincs elég pénzed. Ár: %d $, nálad: %d $'):format(mod.price or 0, money))
    end
    setMoney(lic, money - (mod.price or 0))
    m[key].comps[#m[key].comps + 1] = comp
    saveMods(lic, m)
    msg(src, ('Mod felszerelve: %s → %s (-%d $)'):format(wdef.label, mod.label, mod.price or 0))
    sendArsenal(src)
    if HP_SendLootData then HP_SendLootData(src) end
end)

-- ───────────── festés (tint / kinézet) ─────────────
RegisterNetEvent('hp:gunshop:tint', function(key, idx)
    local src = source
    local lic = HP_License(src)
    local wdef = key and Config.Weapons[key]
    idx = tonumber(idx)
    if not lic or not wdef or idx == nil then return end
    if not owns(lic, key) then return deny(src, 'Előbb vedd meg / szerezd meg a fegyvert.') end
    local tint
    for _, t in ipairs(Config.WeaponTints or {}) do if t.idx == idx then tint = t break end end
    if not tint then return deny(src, 'Ismeretlen festés.') end
    local money = getMoney(lic)
    if money < (tint.price or 0) then
        return deny(src, ('Nincs elég pénzed. Ár: %d $, nálad: %d $'):format(tint.price or 0, money))
    end
    local m = modsAll(lic)
    m[key] = m[key] or { comps = {}, tint = 0 }
    if m[key].tint == idx then return deny(src, 'Ez a festés már rajta van.') end
    setMoney(lic, money - (tint.price or 0))
    m[key].tint = idx
    saveMods(lic, m)
    msg(src, ('Festés: %s → %s (-%d $)'):format(wdef.label, tint.label, tint.price or 0))
    sendArsenal(src)
    if HP_SendLootData then HP_SendLootData(src) end
end)

-- ───────────── lőszer vásárlás ─────────────
-- Egy csomag = a fegyver alap ammo-mennyisége (wdef.ammo). Ár: wdef.ammoPrice,
-- vagy ha nincs megadva, a fegyver árának ~5%-a (min. 200 $).
local function ammoPackPrice(wdef)
    if wdef.ammoPrice then return wdef.ammoPrice end
    return math.max(200, math.floor((wdef.price or 2000) * 0.05))
end

RegisterNetEvent('hp:gunshop:buyammo', function(key)
    local src = source
    local lic = HP_License(src)
    local wdef = key and Config.Weapons[key]
    if not lic or not wdef then return end
    if not owns(lic, key) then return deny(src, 'Előbb vedd meg / szerezd meg a fegyvert.') end
    if (wdef.ammo or 0) <= 1 then return deny(src, 'Ehhez a fegyverhez nem kell lőszer.') end
    local rounds = wdef.ammo
    local price  = ammoPackPrice(wdef)
    local money  = getMoney(lic)
    if money < price then
        return deny(src, ('Nincs elég pénzed. Ár: %d $, nálad: %d $'):format(price, money))
    end
    setMoney(lic, money - price)
    msg(src, ('Lőszer: %s +%d db (-%d $)'):format(wdef.label, rounds, price))
    TriggerClientEvent('hp:arsenal:addammo', src, wdef.hash, rounds)
    if HP_SendLootData then HP_SendLootData(src) end
end)

-- ───────────── admin: fegyver adása / elvétele ─────────────
local function adminReply(src, text)
    if src == 0 then print('[hotpursuit] ' .. text) else msg(src, text) end
end

RegisterCommand('fegyverad', function(src, args)
    local target, key = tonumber(args[1]), (args[2] or ''):lower()
    if not target or not Config.Weapons[key] then
        local keys = {}
        for k in pairs(Config.Weapons) do keys[#keys + 1] = k end
        table.sort(keys)
        return adminReply(src, 'Használat: /fegyverad <ID> <fegyver>  Fegyverek: ' .. table.concat(keys, ', '))
    end
    local name = GetPlayerName(target)
    if not name then return adminReply(src, ('Nincs fent játékos ezzel az ID-val: %d'):format(target)) end
    HP_ArsenalAdd(target, key)
    msg(target, ('Egy admin fegyvert adott: %s'):format(Config.Weapons[key].label))
    adminReply(src, ('%s megkapta: %s'):format(name, Config.Weapons[key].label))
end, true)
