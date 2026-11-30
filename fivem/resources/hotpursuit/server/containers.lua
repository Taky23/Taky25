-- Konténeres (exkluzív) autók: feltörés, tulajdon, újratöltés

local state = {}   -- [i] = { cooldownUntil, lockBy, lockAt }

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 255, 190, 0 }, args = { 'Hot Pursuit', text } })
end

local function ownedList(lic)
    local raw = GetResourceKvpString('owned:' .. lic)
    if not raw or raw == '' then return {} end
    local ok, d = pcall(json.decode, raw)
    return (ok and type(d) == 'table') and d or {}
end

local function owns(lic, key)
    for _, k in ipairs(ownedList(lic)) do if k == key then return true end end
    return false
end

local function addOwned(lic, key)
    local list = ownedList(lic)
    for _, k in ipairs(list) do if k == key then return end end
    list[#list + 1] = key
    SetResourceKvp('owned:' .. lic, json.encode(list))
end

local function stateFor(src)
    local out = {}
    local now = os.time()
    for i in ipairs(Config.Containers) do
        local st = state[i]
        out[i] = st and math.max(0, (st.cooldownUntil or 0) - now) or 0
    end
    TriggerClientEvent('hp:cont:state', src, out)
end

RegisterNetEvent('hp:owned:get', function()
    local src = source
    local lic = HP_License(src)
    TriggerClientEvent('hp:owned:all', src, lic and ownedList(lic) or {})
end)

RegisterNetEvent('hp:cont:state:get', function() stateFor(source) end)

local function deny(src, text) TriggerClientEvent('hp:crack:denied', src, text) end

RegisterNetEvent('hp:crack:start', function(i)
    local src = source
    i = tonumber(i)
    local c = i and Config.Containers[i]
    local lic = HP_License(src)
    if not c or not lic or not Config.ContainerCars[c.car] then return end
    if HP_PursuitRunning and HP_PursuitRunning() then return deny(src, 'Üldözés közben nem lehet konténert törni.') end
    if owns(lic, c.car) then return deny(src, 'Ez az autó már a tiéd.') end
    local st = state[i] or {}
    local now = os.time()
    if (st.cooldownUntil or 0) > now then
        return deny(src, ('A konténer zárva, még %d perc.'):format(math.ceil((st.cooldownUntil - now) / 60)))
    end
    if st.lockBy and st.lockBy ~= src and GetPlayerName(st.lockBy) and now - (st.lockAt or 0) < 30 then
        return deny(src, 'Valaki éppen töri ezt a konténert!')
    end
    st.lockBy, st.lockAt = src, now
    state[i] = st
    TriggerClientEvent('hp:crack:go', src, i)
end)

RegisterNetEvent('hp:crack:fail', function(i)
    local st = state[tonumber(i) or 0]
    if st and st.lockBy == source then st.lockBy = nil end
end)

RegisterNetEvent('hp:crack:done', function(i)
    local src = source
    i = tonumber(i)
    local c = i and Config.Containers[i]
    local st = i and state[i]
    local lic = HP_License(src)
    if not c or not st or st.lockBy ~= src or not lic then return end
    if os.time() - (st.lockAt or 0) < 2 then return end
    st.lockBy = nil
    if owns(lic, c.car) then return end
    addOwned(lic, c.car)
    st.cooldownUntil = os.time() + (Config.ContainerCooldown or 900)
    local car = Config.ContainerCars[c.car]
    msg(-1, ('%s feltört egy konténert, és megszerezte: %s! (A konténer %d percig zárva.)')
        :format(GetPlayerName(src) or '?', car.label, math.floor((Config.ContainerCooldown or 900) / 60)))
    if HP_Award then HP_Award(src, 50, { containers = 1 }) end
    TriggerClientEvent('hp:owned:all', src, ownedList(lic))
    TriggerClientEvent('hp:crack:reward', src, i)
    stateFor(-1)
end)

AddEventHandler('playerDropped', function()
    local src = source
    for _, st in pairs(state) do if st.lockBy == src then st.lockBy = nil end end
end)

-- ───────────── admin: konténeres autó elvétele / adása ─────────────
--   /autoelvetel <autó>          mindenkitől elveszi
--   /autoelvetel <autó> <ID>     csak attól a játékostól (szerver-ID, lásd /id vagy txAdmin)
--   /autoad <autó> <ID>          odaadja a játékosnak

local function adminReply(src, text)
    if src == 0 then print('[hotpursuit] ' .. text) else msg(src, text) end
end

local function carKeysText()
    local keys = {}
    for k in pairs(Config.ContainerCars) do keys[#keys + 1] = k end
    table.sort(keys)
    return table.concat(keys, ', ')
end

local function refreshOwned(p)
    local lic = HP_License(p)
    TriggerClientEvent('hp:owned:all', p, lic and ownedList(lic) or {})
end

local function removeFromKvp(k, key)
    local ok, list = pcall(json.decode, GetResourceKvpString(k) or '[]')
    if not ok or type(list) ~= 'table' then return false end
    local out, changed = {}, false
    for _, v in ipairs(list) do
        if v == key then changed = true else out[#out + 1] = v end
    end
    if changed then SetResourceKvp(k, json.encode(out)) end
    return changed
end

RegisterCommand('autoelvetel', function(src, args)
    local key = (args[1] or ''):lower()
    if not Config.ContainerCars[key] then
        return adminReply(src, 'Használat: /autoelvetel <autó> [ID]   Autók: ' .. carKeysText())
    end
    local label = Config.ContainerCars[key].label
    local target = tonumber(args[2])
    if target then
        local name = GetPlayerName(target)
        local lic = name and HP_License(target)
        if not lic then return adminReply(src, ('Nincs fent játékos ezzel az ID-val: %d'):format(target)) end
        if removeFromKvp('owned:' .. lic, key) then
            refreshOwned(target)
            msg(target, ('Egy admin elvette tőled: %s'):format(label))
            return adminReply(src, ('%s elvéve tőle: %s (ID %d).'):format(label, name, target))
        end
        return adminReply(src, ('%s (ID %d) nem rendelkezik ezzel: %s'):format(name, target, label))
    end
    local keys = {}
    local h = StartFindKvp('owned:')
    if h ~= -1 then
        while true do
            local k = FindKvp(h)
            if not k then break end
            keys[#keys + 1] = k
        end
        EndFindKvp(h)
    end
    local removed = 0
    for _, k in ipairs(keys) do if removeFromKvp(k, key) then removed = removed + 1 end end
    for _, id in ipairs(GetPlayers()) do refreshOwned(tonumber(id)) end
    adminReply(src, ('%s elvéve %d játékostól.'):format(label, removed))
end, true)

RegisterCommand('autoad', function(src, args)
    local key = (args[1] or ''):lower()
    local target = tonumber(args[2])
    if not Config.ContainerCars[key] or not target then
        return adminReply(src, 'Használat: /autoad <autó> <ID>   Autók: ' .. carKeysText())
    end
    local name = GetPlayerName(target)
    local lic = name and HP_License(target)
    if not lic then return adminReply(src, ('Nincs fent játékos ezzel az ID-val: %d'):format(target)) end
    addOwned(lic, key)
    refreshOwned(target)
    local label = Config.ContainerCars[key].label
    msg(target, ('Egy admin neked adta: %s! Megtalálod a garázsban.'):format(label))
    adminReply(src, ('%s odaadva neki: %s (ID %d).'):format(label, name, target))
end, true)

-- /id – mindenki láthatja a saját és a fent lévők ID-ját
RegisterCommand('id', function(src)
    if src == 0 then return end
    msg(src, ('A te ID-d: %d'):format(src))
    local list = {}
    for _, id in ipairs(GetPlayers()) do list[#list + 1] = ('%s: %s'):format(id, GetPlayerName(id) or '?') end
    msg(src, 'Fent vannak: ' .. table.concat(list, ',  '))
end, false)

-- ID-lista az ID-rendszerhez
RegisterNetEvent('hp:ids:get', function()
    local out = {}
    for _, id in ipairs(GetPlayers()) do
        out[#out + 1] = { id = tonumber(id), name = GetPlayerName(id) or '?' }
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    TriggerClientEvent('hp:ids:list', source, out)
end)
