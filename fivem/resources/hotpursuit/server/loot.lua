-- Zsákmány & Inventory: perzisztens pénz + tárgyak, széf-feltörés, eladás, OP-autó bolt
--   Minden adat KVP-ben, license alapján mentve (túléli a restartot):
--     money:<lic>  = pénz (int)        inv:<lic> = { itemKey = darab }
--     owned:<lic>  = megszerzett autók (közös a konténeres autókkal → garázsban megjelenik)

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 255, 190, 0 }, args = { 'Hot Pursuit', text } })
end

-- ───────────── pénz ─────────────
local function getMoney(lic)
    return GetResourceKvpInt('money:' .. lic) or 0
end
local function setMoney(lic, n)
    if n < 0 then n = 0 end
    if n > 2000000000 then n = 2000000000 end
    SetResourceKvpInt('money:' .. lic, math.floor(n))
end
local function addMoney(lic, n) setMoney(lic, getMoney(lic) + n) end

-- ───────────── inventory ─────────────
local function getInv(lic)
    local raw = GetResourceKvpString('inv:' .. lic)
    if not raw or raw == '' then return {} end
    local ok, d = pcall(json.decode, raw)
    return (ok and type(d) == 'table') and d or {}
end
local function saveInv(lic, inv) SetResourceKvp('inv:' .. lic, json.encode(inv)) end
local function addItem(lic, key, count)
    if not Config.Items[key] then return end
    local inv = getInv(lic)
    inv[key] = (inv[key] or 0) + (count or 1)
    if inv[key] <= 0 then inv[key] = nil end
    saveInv(lic, inv)
end

-- ───────────── megszerzett autók (közös a konténeressel) ─────────────
local function ownedList(lic)
    local raw = GetResourceKvpString('owned:' .. lic)
    if not raw or raw == '' then return {} end
    local ok, d = pcall(json.decode, raw)
    return (ok and type(d) == 'table') and d or {}
end
local function ownsCar(lic, key)
    for _, k in ipairs(ownedList(lic)) do if k == key then return true end end
    return false
end
local function addOwnedCar(lic, key)
    local list = ownedList(lic)
    for _, k in ipairs(list) do if k == key then return end end
    list[#list + 1] = key
    SetResourceKvp('owned:' .. lic, json.encode(list))
end

-- ───────────── per-játékos állapot (memóriában) ─────────────
local cooldown = {}   -- cooldown[lic] = { [safeIndex] = untilEpoch }
local started  = {}   -- started[lic]  = { [safeIndex] = startEpoch }  (csalás-véd.)
local easy     = {}   -- easy[lic] = true  (lockpick aktív a köv. feltöréshez)

local function cdLeft(lic, i)
    local t = cooldown[lic] and cooldown[lic][i]
    return t and math.max(0, t - os.time()) or 0
end

-- adatcsomag a kliensnek (pénz + inventory + cooldownok)
local function sendData(src)
    local lic = HP_License(src)
    if not lic then return end
    local cds = {}
    for i in ipairs(Config.Safes) do cds[i] = cdLeft(lic, i) end
    TriggerClientEvent('hp:loot:data', src, {
        money = getMoney(lic),
        inv = getInv(lic),
        cd = cds,
        easy = easy[lic] and true or false,
    })
end

RegisterNetEvent('hp:loot:data:get', function() sendData(source) end)

-- más fájlok (arsenal.lua) is frissíthetik a pénz/egyenleg kijelzőt
function HP_SendLootData(src) sendData(src) end

-- Globális pénz-hozzáférés más fájloknak (heist.lua). A HUD is frissül.
function HP_GiveMoney(src, amount)
    local lic = HP_License(src)
    if not lic then return false end
    amount = math.floor(tonumber(amount) or 0)
    if amount == 0 then return true end
    addMoney(lic, amount)
    sendData(src)
    return true
end
function HP_GetMoneyFor(src)
    local lic = HP_License(src)
    if not lic then return 0 end
    return getMoney(lic)
end

-- ───────────── széf feltörése ─────────────
local function deny(src, text) TriggerClientEvent('hp:loot:denied', src, text) end

RegisterNetEvent('hp:loot:crack:start', function(i)
    local src = source
    i = tonumber(i)
    local lic = HP_License(src)
    if not i or not Config.Safes[i] or not lic then return end
    if HP_PursuitRunning and HP_PursuitRunning() then return deny(src, 'Üldözés/verseny közben nem lehet széfet törni.') end
    local left = cdLeft(lic, i)
    if left > 0 then return deny(src, ('Ez a széf neked még %d percig zárva.'):format(math.ceil(left / 60))) end
    started[lic] = started[lic] or {}
    started[lic][i] = os.time()
    local useEasy = easy[lic] and true or false
    easy[lic] = nil   -- elhasználtuk (ha volt)
    TriggerClientEvent('hp:loot:crack:go', src, i, useEasy)
end)

RegisterNetEvent('hp:loot:crack:fail', function(i)
    local lic = HP_License(source)
    i = tonumber(i)
    if lic and started[lic] then started[lic][i] = nil end
end)

-- az i. loot-pont szint-profilja (lada / szef)
local function profFor(i)
    local s = Config.Safes[i]
    local key = (s and s.level) or Config.CrackLevelDefault
    return Config.CrackLevels[key] or Config.CrackLevels[Config.CrackLevelDefault]
end

-- súlyozott húzás egy adott loot-táblából
local function rollItem(tbl)
    tbl = tbl or {}
    local total = 0
    for _, e in ipairs(tbl) do total = total + (e.weight or 0) end
    if total <= 0 then return nil end
    local r = math.random(total)
    local acc = 0
    for _, e in ipairs(tbl) do
        acc = acc + (e.weight or 0)
        if r <= acc then return e.item end
    end
    return nil
end

RegisterNetEvent('hp:loot:crack:done', function(i)
    local src = source
    i = tonumber(i)
    local lic = HP_License(src)
    if not i or not Config.Safes[i] or not lic then return end
    local st = started[lic] and started[lic][i]
    if not st then return end                       -- nem is kezdett feltörést (szerver nem indította)
    started[lic][i] = nil
    if cdLeft(lic, i) > 0 then return end

    local entry = Config.Safes[i]
    local prof = profFor(i)

    -- FEGYVER-STASH: konkrét fegyvert ad (pénz/tárgy helyett)
    if entry and entry.weapon then
        local wdef = Config.Weapons and Config.Weapons[entry.weapon]
        cooldown[lic] = cooldown[lic] or {}
        cooldown[lic][i] = os.time() + (prof.cooldown or 1200)
        if HP_ArsenalAdd then HP_ArsenalAdd(src, entry.weapon) end
        if HP_Award then HP_Award(src, 20, { safes = 1 }) end
        TriggerClientEvent('hp:loot:reward', src, { weapon = (wdef and wdef.label) or entry.weapon })
        sendData(src)
        return
    end

    -- pénz (szint szerint)
    local money = math.random(prof.moneyMin or 0, prof.moneyMax or 0)
    addMoney(lic, money)

    -- tárgyak (szint loot-táblájából)
    local got = {}   -- { key, ... }
    for _ = 1, (prof.rolls or 1) do
        local key = rollItem(prof.table)
        if key and Config.Items[key] then
            addItem(lic, key, 1)
            got[#got + 1] = key
        end
    end

    -- cooldown (szint szerint)
    cooldown[lic] = cooldown[lic] or {}
    cooldown[lic][i] = os.time() + (prof.cooldown or 600)

    -- pár pont is jár a ranglistához
    if HP_Award then HP_Award(src, 10, { safes = 1 }) end

    -- összefoglaló a kliensnek
    local items = {}
    for _, k in ipairs(got) do
        items[#items + 1] = { label = Config.Items[k].label, emoji = Config.Items[k].emoji or '' }
    end
    TriggerClientEvent('hp:loot:reward', src, { money = money, items = items })
    sendData(src)
end)

-- ───────────── eladás ─────────────
RegisterNetEvent('hp:loot:sell', function(key)
    local src = source
    local lic = HP_License(src)
    local item = key and Config.Items[key]
    if not lic or not item then return end
    if (item.value or 0) <= 0 then return deny(src, 'Ez a tárgy nem eladható.') end
    local inv = getInv(lic)
    local count = inv[key] or 0
    if count <= 0 then return deny(src, 'Nincs ilyen tárgyad.') end
    inv[key] = nil
    saveInv(lic, inv)
    local total = count * item.value
    addMoney(lic, total)
    msg(src, ('Eladva: %d× %s → +%d $'):format(count, item.label, total))
    sendData(src)
end)

RegisterNetEvent('hp:loot:sellall', function()
    local src = source
    local lic = HP_License(src)
    if not lic then return end
    local inv = getInv(lic)
    local total, lines = 0, 0
    for key, count in pairs(inv) do
        local item = Config.Items[key]
        if item and (item.value or 0) > 0 and count > 0 then
            total = total + count * item.value
            lines = lines + 1
            inv[key] = nil
        end
    end
    if total <= 0 then return deny(src, 'Nincs eladható tárgyad.') end
    saveInv(lic, inv)
    addMoney(lic, total)
    msg(src, ('Mindent eladtál (%d féle) → +%d $'):format(lines, total))
    sendData(src)
end)

-- ───────────── tárgy használata (lockpick) ─────────────
RegisterNetEvent('hp:loot:use', function(key)
    local src = source
    local lic = HP_License(src)
    local item = key and Config.Items[key]
    if not lic or not item or not item.use then return end
    local inv = getInv(lic)
    if (inv[key] or 0) <= 0 then return deny(src, 'Nincs ilyen tárgyad.') end
    if item.use == 'easycrack' then
        if easy[lic] then return deny(src, 'Már aktív egy lockpick a következő feltöréshez.') end
        addItem(lic, key, -1)
        easy[lic] = true
        msg(src, 'Lockpick élesítve: a következő széf-feltörés könnyebb lesz. 🔓')
    end
    sendData(src)
end)

-- ───────────── átadás másik játékosnak ─────────────
RegisterNetEvent('hp:inv:give', function(targetId, key)
    local src = source
    local lic = HP_License(src)
    local item = key and Config.Items[key]
    targetId = tonumber(targetId)
    if not lic or not item or not targetId then return end
    if targetId == src then return deny(src, 'Magadnak nem adhatsz.') end
    local tlic = HP_License(targetId)
    if not tlic then return deny(src, 'A másik játékos nem elérhető.') end
    local inv = getInv(lic)
    if (inv[key] or 0) <= 0 then return deny(src, 'Nincs ilyen tárgyad.') end
    addItem(lic, key, -1)
    addItem(tlic, key, 1)
    msg(src, ('Átadtál: 1× %s → %s'):format(item.label, GetPlayerName(targetId) or ('#' .. targetId)))
    msg(targetId, ('Kaptál: 1× %s ← %s'):format(item.label, GetPlayerName(src) or ('#' .. src)))
    sendData(src)
    sendData(targetId)
end)

-- ───────────── pénz átadása másik játékosnak ─────────────
RegisterNetEvent('hp:inv:givemoney', function(targetId, amount)
    local src = source
    local lic = HP_License(src)
    targetId, amount = tonumber(targetId), tonumber(amount)
    if not lic or not targetId or not amount then return end
    amount = math.floor(amount)
    if amount <= 0 then return deny(src, 'Érvénytelen összeg.') end
    if targetId == src then return deny(src, 'Magadnak nem adhatsz.') end
    local tlic = HP_License(targetId)
    if not tlic then return deny(src, 'A másik játékos nem elérhető.') end
    if getMoney(lic) < amount then return deny(src, 'Nincs ennyi pénzed.') end
    addMoney(lic, -amount)
    addMoney(tlic, amount)
    msg(src, ('Átutaltál %d $-t → %s'):format(amount, GetPlayerName(targetId) or ('#' .. targetId)))
    msg(targetId, ('Kaptál %d $-t ← %s'):format(amount, GetPlayerName(src) or ('#' .. src)))
    sendData(src)
    sendData(targetId)
end)

-- ───────────── földre rakás (drop) + felvétel ─────────────
local drops = {}       -- drops[id] = { key, x, y, z }
local dropSeq = 0

RegisterNetEvent('hp:inv:drop', function(key, x, y, z)
    local src = source
    local lic = HP_License(src)
    local item = key and Config.Items[key]
    if not lic or not item then return end
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not x or not y or not z then return end
    local inv = getInv(lic)
    if (inv[key] or 0) <= 0 then return deny(src, 'Nincs ilyen tárgyad.') end
    addItem(lic, key, -1)
    dropSeq = dropSeq + 1
    local id = dropSeq
    drops[id] = { key = key, x = x, y = y, z = z }
    TriggerClientEvent('hp:inv:drop:spawn', -1, id, key, x, y, z)
    msg(src, ('Leraktál: 1× %s'):format(item.label))
    sendData(src)
end)

RegisterNetEvent('hp:inv:pickup', function(id)
    local src = source
    local lic = HP_License(src)
    id = tonumber(id)
    if not lic or not id then return end
    local d = drops[id]
    if not d then return end          -- már felvette valaki más
    drops[id] = nil                   -- azonnal lefoglaljuk (dupla felvétel ellen)
    addItem(lic, d.key, 1)
    TriggerClientEvent('hp:inv:drop:remove', -1, id)
    local item = Config.Items[d.key]
    msg(src, ('Felvettél: 1× %s'):format(item and item.label or d.key))
    sendData(src)
end)

-- belépéskor a kliens lekéri a már földön heverő dropokat
RegisterNetEvent('hp:inv:drops:get', function()
    local src = source
    for id, d in pairs(drops) do
        TriggerClientEvent('hp:inv:drop:spawn', src, id, d.key, d.x, d.y, d.z)
    end
end)

-- ───────────── bolt: OP-autó vásárlás ─────────────
RegisterNetEvent('hp:shop:buy', function(key)
    local src = source
    local lic = HP_License(src)
    local car = key and Config.ShopCars[key]
    if not lic or not car then return end
    if ownsCar(lic, key) then return deny(src, 'Ez az autó már a tiéd.') end
    local money = getMoney(lic)
    if money < (car.price or 0) then
        return deny(src, ('Nincs elég pénzed. Ár: %d $, nálad: %d $'):format(car.price or 0, money))
    end
    setMoney(lic, money - (car.price or 0))
    addOwnedCar(lic, key)
    msg(src, ('Megvetted: %s (-%d $). Megtalálod a garázsban! 🏎️'):format(car.label, car.price or 0))
    TriggerClientEvent('hp:owned:all', src, ownedList(lic))   -- garázs frissítése
    sendData(src)
end)

-- ───────────── /penz (egyenleg) + admin pénz ─────────────
RegisterCommand('penz', function(src)
    if src == 0 then return end
    local lic = HP_License(src)
    if lic then msg(src, ('Egyenleged: %d $'):format(getMoney(lic))) end
end, false)

local function adminReply(src, text)
    if src == 0 then print('[hotpursuit] ' .. text) else msg(src, text) end
end

-- /penzad <ID> <összeg>   (negatív összeg = elvétel)
RegisterCommand('penzad', function(src, args)
    local target, amount = tonumber(args[1]), tonumber(args[2])
    if not target or not amount then return adminReply(src, 'Használat: /penzad <ID> <összeg>') end
    local name = GetPlayerName(target)
    local lic = name and HP_License(target)
    if not lic then return adminReply(src, ('Nincs fent játékos ezzel az ID-val: %d'):format(target)) end
    addMoney(lic, amount)
    msg(target, ('Egy admin %+d $-t írt a számládra. Egyenleg: %d $'):format(amount, getMoney(lic)))
    adminReply(src, ('%s egyenlege módosítva (%+d $). Új: %d $'):format(name, amount, getMoney(lic)))
    sendData(target)
end, true)

-- /penzel <ID> <összeg>   (pénz elvétele; az összeget pozitívan írd)
RegisterCommand('penzel', function(src, args)
    local target, amount = tonumber(args[1]), tonumber(args[2])
    if not target or not amount then return adminReply(src, 'Használat: /penzel <ID> <összeg>') end
    amount = math.abs(amount)
    local name = GetPlayerName(target)
    local lic = name and HP_License(target)
    if not lic then return adminReply(src, ('Nincs fent játékos ezzel az ID-val: %d'):format(target)) end
    addMoney(lic, -amount)
    msg(target, ('Egy admin levont %d $-t. Egyenleg: %d $'):format(amount, getMoney(lic)))
    adminReply(src, ('%s egyenlegéből levonva %d $. Új: %d $'):format(name, amount, getMoney(lic)))
    sendData(target)
end, true)

AddEventHandler('playerDropped', function()
    local src = source
    local lic = HP_License(src)
    if lic then started[lic] = nil; easy[lic] = nil end   -- cooldown marad (memóriában az adott session-re)
end)

-- ───────────── széfek helyének mozgatása (mint a konténerek) ─────────────
local locs = {}
local nextMoveAt = 0

local function numLocs(i)
    local s = Config.Safes[i]
    return s and s.locations and #s.locations or 1
end
local function saveLocs() SetResourceKvp('safe:locs', json.encode({ locs = locs, nextAt = nextMoveAt })) end
local function sendLocs(target) TriggerClientEvent('hp:loot:locs', target, locs) end

local function reroll(i)
    local s = Config.Safes[i]
    local n = numLocs(i)
    if (s and s.fixed) or n <= 1 then locs[i] = 1 return end   -- fix stash (pl. fegyver) nem mozog
    local new = locs[i]
    while new == locs[i] do new = math.random(n) end
    locs[i] = new
end
local function moveAll(announce)
    for i in ipairs(Config.Safes) do reroll(i) end
    nextMoveAt = os.time() + (Config.SafeMoveInterval or 5400)
    saveLocs()
    sendLocs(-1)
    if announce then msg(-1, 'A széfek új helyre kerültek… 🔐') end
end

RegisterNetEvent('hp:loot:locs:get', function() sendLocs(source) end)

CreateThread(function()
    math.randomseed(os.time() + GetGameTimer())
    local raw = GetResourceKvpString('safe:locs')
    local ok, d = pcall(json.decode, raw or '')
    if ok and type(d) == 'table' and type(d.locs) == 'table' then
        for i in ipairs(Config.Safes) do
            local v = tonumber(d.locs[i])
            locs[i] = (v and v >= 1 and v <= numLocs(i)) and v or 1
        end
        nextMoveAt = tonumber(d.nextAt) or 0
    else
        for i in ipairs(Config.Safes) do locs[i] = 1 end
    end
    if os.time() >= nextMoveAt then moveAll(false) else sendLocs(-1) end
    while true do
        Wait(60000)
        if os.time() >= nextMoveAt then moveAll(true) end
    end
end)
