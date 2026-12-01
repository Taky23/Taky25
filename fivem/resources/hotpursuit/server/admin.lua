-- Admin menü – szerver oldal
-- Minden műveletet itt is ellenőrzünk: csak az használhatja, akinek van joga a parancsokhoz
-- (a txAdmin / server.cfg szerinti admin: add_ace group.admin command allow).

local function isAdmin(src)
    return src and src > 0 and (IsPlayerAceAllowed(src, 'command') or IsPlayerAceAllowed(src, 'hotpursuit.admin'))
end

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 255, 46, 126 }, args = { 'Admin', text } })
end

local function toast(src, text, kind)
    TriggerClientEvent('hp:adm:toast', src, text, kind or 'ok')
end

-- ── napszak (restart után is megmarad) ──
local timeOverride = nil
do
    local raw = GetResourceKvpString('time')
    if raw and raw ~= '' then
        local ok, d = pcall(json.decode, raw)
        if ok and type(d) == 'table' then timeOverride = d end
    end
end

-- ── NPC-k (restart után is megmarad) ──
local noNPCs = Config.NoNPCs
do
    local v = GetResourceKvpString('npcs')
    if v == 'off' then noNPCs = true elseif v == 'on' then noNPCs = false end
end

RegisterNetEvent('hp:world:get', function()
    TriggerClientEvent('hp:world:time', source, timeOverride)
    TriggerClientEvent('hp:world:npcs', source, noNPCs)
end)

-- ── adatok a menühöz ──
local function status(id)
    local ffa = HP_FFAPlayers and HP_FFAPlayers() or {}
    if ffa[id] then return 'FFA' end
    if HP_PursuitRunning and HP_PursuitRunning() then return 'Üldözés' end
    if HP_RaceRunning and HP_RaceRunning() then return 'Verseny' end
    return 'Szabad'
end

local frozen = {}

local function menuData()
    local players = {}
    for _, s in ipairs(GetPlayers()) do
        local id = tonumber(s)
        players[#players + 1] = { id = id, name = GetPlayerName(id) or '?', ping = GetPlayerPing(id), status = status(id), frozen = frozen[id] or false }
    end
    table.sort(players, function(a, b) return a.id < b.id end)

    local tracks = {}
    local h = StartFindKvp('track:')
    if h ~= -1 then
        while true do
            local k = FindKvp(h)
            if not k then break end
            local ok, d = pcall(json.decode, GetResourceKvpString(k) or '')
            if ok and type(d) == 'table' and d.name then tracks[#tracks + 1] = { name = d.name, cps = d.cps and #d.cps or 0 } end
        end
        EndFindKvp(h)
    end
    table.sort(tracks, function(a, b) return a.name:lower() < b.name:lower() end)

    local conts = {}
    local locs, nextAt = {}, 0
    if HP_ContInfo then locs, nextAt = HP_ContInfo() end
    for i, c in ipairs(Config.Containers) do
        conts[#conts + 1] = { i = i, label = Config.ContainerCars[c.car].label, loc = locs[i] or 1, count = #c.locations }
    end

    local contCars = {}
    for k, c in pairs(Config.ContainerCars) do contCars[#contCars + 1] = { key = k, label = c.label } end
    table.sort(contCars, function(a, b) return a.label < b.label end)

    return {
        players = players, tracks = tracks, conts = conts, contCars = contCars,
        contMoveIn = math.max(0, (nextAt or 0) - os.time()),
        pursuit = HP_PursuitRunning and HP_PursuitRunning() or false,
        race = HP_RaceRunning and HP_RaceRunning() or false,
        ffaCount = (function() local n = 0 for _ in pairs(HP_FFAPlayers and HP_FFAPlayers() or {}) do n = n + 1 end return n end)(),
        time = timeOverride, npcs = not noNPCs,
        weather = GetResourceKvpString('weather') or Config.Weather,
    }
end

RegisterNetEvent('hp:adm:open', function()
    local src = source
    if not isAdmin(src) then
        TriggerClientEvent('hp:adm:denied', src)
        return
    end
    TriggerClientEvent('hp:adm:data', src, menuData(), true)
end)

RegisterNetEvent('hp:adm:refresh', function()
    local src = source
    if isAdmin(src) then TriggerClientEvent('hp:adm:data', src, menuData(), false) end
end)

-- ── műveletek ──
local WEATHER_KEYS = { nap = true, tiszta = true, felhos = true, borus = true, kod = true, eso = true, vihar = true, ho = true }

local function valid(id)
    return id and GetPlayerName(id) ~= nil
end

RegisterNetEvent('hp:adm:act', function(a)
    local src = source
    if not isAdmin(src) or type(a) ~= 'table' then return end
    local t = tonumber(a.target)
    local act = a.act
    local tname = t and GetPlayerName(t) or '?'

    -- játékosra vonatkozók
    if act == 'goto' and valid(t) then
        local c = GetEntityCoords(GetPlayerPed(t))
        TriggerClientEvent('hp:adm:tp', src, c.x, c.y, c.z)
        toast(src, 'Odateleportáltál: ' .. tname)
    elseif act == 'bring' and valid(t) then
        local c = GetEntityCoords(GetPlayerPed(src))
        TriggerClientEvent('hp:adm:tp', t, c.x + 1.5, c.y, c.z)
        toast(src, 'Idehoztad: ' .. tname)
    elseif act == 'heal' and valid(t) then
        TriggerClientEvent('hp:adm:heal', t)
        toast(src, 'Meggyógyítva: ' .. tname)
    elseif act == 'fix' and valid(t) then
        TriggerClientEvent('hp:adm:fix', t)
        toast(src, 'Autó megjavítva: ' .. tname)
    elseif act == 'givecar' and valid(t) and type(a.model) == 'string' and a.model:match('^[%w_]+$') then
        TriggerClientEvent('hp:adm:car', t, a.model)
        toast(src, ('%s kapott egy autót: %s'):format(tname, a.model))
    elseif act == 'contgive' and valid(t) and Config.ContainerCars[a.key or ''] then
        ExecuteCommand(('autoad %s %d'):format(a.key, t))
        toast(src, ('%s megkapta: %s'):format(tname, Config.ContainerCars[a.key].label))
    elseif act == 'conttake' and valid(t) and Config.ContainerCars[a.key or ''] then
        ExecuteCommand(('autoelvetel %s %d'):format(a.key, t))
        toast(src, ('%s elvesztette: %s'):format(tname, Config.ContainerCars[a.key].label))
    elseif act == 'freeze' and valid(t) then
        frozen[t] = not frozen[t]
        TriggerClientEvent('hp:adm:freeze', t, frozen[t])
        toast(src, (frozen[t] and 'Lefagyasztva: ' or 'Kiengedve: ') .. tname)
    elseif act == 'kick' and valid(t) then
        if t == src then toast(src, 'Magadat nem rúghatod ki.', 'err') return end
        local reason = (type(a.reason) == 'string' and a.reason ~= '') and a.reason:sub(1, 120) or 'Kirúgott egy admin.'
        DropPlayer(t, reason)
        toast(src, 'Kirúgva: ' .. tname)

    -- világ
    elseif act == 'weather' and WEATHER_KEYS[a.key or ''] then
        ExecuteCommand('idojaras ' .. a.key)
        toast(src, 'Időjárás átállítva')
    elseif act == 'time' then
        local hr, mn = tonumber(a.h), tonumber(a.m) or 0
        if hr == nil then
            timeOverride = nil
            DeleteResourceKvp('time')
            toast(src, 'A napszak újra magától telik')
        else
            timeOverride = { h = math.floor(hr) % 24, m = math.floor(mn) % 60 }
            SetResourceKvp('time', json.encode(timeOverride))
            toast(src, ('Napszak: %02d:%02d'):format(timeOverride.h, timeOverride.m))
        end
        TriggerClientEvent('hp:world:time', -1, timeOverride)
    elseif act == 'npcs' then
        noNPCs = not (a.on and true or false)
        SetResourceKvp('npcs', noNPCs and 'off' or 'on')
        TriggerClientEvent('hp:world:npcs', -1, noNPCs)
        toast(src, noNPCs and 'Forgalom és gyalogosok kikapcsolva' or 'Forgalom és gyalogosok bekapcsolva')

    -- játék
    elseif act == 'pursuit' then
        ExecuteCommand('uldozes')
        toast(src, 'Üldözés indítása…')
    elseif act == 'stop' then
        ExecuteCommand('stop')
        toast(src, 'Leállítva')
    elseif act == 'race' and type(a.track) == 'string' then
        ExecuteCommand('verseny ' .. (a.track:gsub('[;"\r\n]', '')))
        toast(src, 'Verseny indítása: ' .. a.track)
    elseif act == 'ffarestart' then
        if HP_FFARestart and HP_FFARestart() then toast(src, 'Új FFA kör indult') else toast(src, 'Senki sincs az FFA-ban', 'err') end
    elseif act == 'konttp' and Config.Containers[tonumber(a.i) or 0] then
        TriggerClientEvent('hp:cont:tp', src, tonumber(a.i))
    elseif act == 'kontmove' and Config.Containers[tonumber(a.i) or 0] and tonumber(a.loc) then
        ExecuteCommand(('kontmozgat %d %d'):format(tonumber(a.i), tonumber(a.loc)))
        toast(src, ('%d. konténer a(z) %d. helyre téve'):format(tonumber(a.i), tonumber(a.loc)))

    -- szerver
    elseif act == 'announce' and type(a.text) == 'string' and a.text ~= '' then
        TriggerClientEvent('hp:adm:announce', -1, a.text:sub(1, 160), GetPlayerName(src))
        toast(src, 'Bejelentés elküldve')
    elseif act == 'lobby' then
        TriggerClientEvent('hp:adm:lobby', -1)
        toast(src, 'Mindenki a lobbiba küldve (aki nincs körben)')
    elseif act == 'cleanup' then
        local n = 0
        for _, veh in ipairs(GetAllVehicles()) do
            local empty = true
            for seat = -1, 6 do
                local p = GetPedInVehicleSeat(veh, seat)
                if p ~= 0 and IsPedAPlayer(p) then empty = false break end
            end
            if empty then DeleteEntity(veh) n = n + 1 end
        end
        toast(src, n .. ' üres autó törölve')
    else
        return
    end

    -- frissített adatok vissza a menübe
    SetTimeout(400, function()
        if GetPlayerName(src) then TriggerClientEvent('hp:adm:data', src, menuData(), false) end
    end)
end)

AddEventHandler('playerDropped', function() frozen[source] = nil end)
