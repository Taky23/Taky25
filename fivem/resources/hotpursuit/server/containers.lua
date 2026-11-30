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
