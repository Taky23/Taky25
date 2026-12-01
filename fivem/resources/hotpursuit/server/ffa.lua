-- FFA aréna (mindenki mindenki ellen) – szerver oldal
-- Körök, ölések, sorozatok, kill feed, örök ranglista (ffastat:<license>), újraéledési pontok (ffa:spawns)

local C = Config.FFA
local players = {}        -- [src] = { kills, deaths, streak, best, name }
local roundEndsAt = 0     -- os.time()
local paused = false      -- kör vége utáni szünet

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 255, 80, 80 }, args = { 'FFA', text } })
end

local function count()
    local n = 0
    for _ in pairs(players) do n = n + 1 end
    return n
end

local function toAll(ev, ...)
    for src in pairs(players) do TriggerClientEvent(ev, src, ...) end
end

-- ── újraéledési pontok ──
local function getSpawns()
    local raw = GetResourceKvpString('ffa:spawns')
    if raw and raw ~= '' then
        local ok, d = pcall(json.decode, raw)
        if ok and type(d) == 'table' and #d > 0 then return d, true end
    end
    return C.spawns, false
end

-- ── örök statisztika ──
local function statKey(src)
    local lic = HP_License and HP_License(src)
    return lic and ('ffastat:' .. lic) or nil
end
local function addStat(src, field, n)
    local key = statKey(src)
    if not key then return end
    local raw = GetResourceKvpString(key)
    local d = (raw and raw ~= '' and json.decode(raw)) or { kills = 0, deaths = 0, best = 0, wins = 0 }
    d.name = GetPlayerName(src) or d.name
    if field == 'best' then
        if n > (d.best or 0) then d.best = n else return end
    else
        d[field] = (d[field] or 0) + n
    end
    SetResourceKvp(key, json.encode(d))
end

-- ── eredménytábla ──
local function board()
    local list = {}
    for src, p in pairs(players) do
        list[#list + 1] = { id = src, name = p.name, kills = p.kills, deaths = p.deaths, streak = p.streak, best = p.best }
    end
    table.sort(list, function(a, b)
        if a.kills ~= b.kills then return a.kills > b.kills end
        return a.deaths < b.deaths
    end)
    return list
end

local function sendState()
    toAll('hp:ffa:state', { board = board(), endsAt = roundEndsAt - os.time(), goal = C.killGoal, paused = paused })
end

local function newRound()
    for _, p in pairs(players) do p.kills, p.deaths, p.streak, p.best = 0, 0, 0, 0 end
    roundEndsAt = os.time() + C.roundSeconds
    paused = false
    toAll('hp:ffa:banner', { title = 'ÚJ KÖR', sub = ('%d ölésig vagy %d percig'):format(C.killGoal, C.roundSeconds // 60), kind = 'info' })
    sendState()
end

local function endRound()
    if paused then return end
    paused = true
    local b = board()
    if b[1] and b[1].kills > 0 then addStat(b[1].id, 'wins', 1) end
    toAll('hp:ffa:result', { board = b })
    SetTimeout(10000, function()
        if count() > 0 then newRound() else paused = false end
    end)
end

-- kör ideje
CreateThread(function()
    while true do
        Wait(1000)
        if count() > 0 and not paused and roundEndsAt > 0 and os.time() >= roundEndsAt then endRound() end
    end
end)

-- ── belépés / kilépés ──
local function join(src)
    if players[src] then return end
    if HP_PursuitRunning and HP_PursuitRunning() then
        msg(src, 'Üldözés közben nem lehet belépni.')
        return
    end
    players[src] = { kills = 0, deaths = 0, streak = 0, best = 0, name = GetPlayerName(src) or ('#' .. src) }
    if count() == 1 or roundEndsAt == 0 or (os.time() >= roundEndsAt and not paused) then
        roundEndsAt = os.time() + C.roundSeconds
        paused = false
    end
    TriggerClientEvent('hp:ffa:joined', src, { spawns = getSpawns() })
    for other in pairs(players) do
        if other ~= src then TriggerClientEvent('hp:ffa:feed', other, { text = players[src].name .. ' belépett', kind = 'info' }) end
    end
    sendState()
end

local function leave(src, silent)
    local p = players[src]
    if not p then return end
    players[src] = nil
    if not silent then TriggerClientEvent('hp:ffa:left', src) end
    for other in pairs(players) do TriggerClientEvent('hp:ffa:feed', other, { text = p.name .. ' kilépett', kind = 'info' }) end
    if count() == 0 then roundEndsAt = 0 else sendState() end
end

RegisterNetEvent('hp:ffa:leaveMe', function() leave(source, true) end)
AddEventHandler('playerDropped', function() leave(source, true) end)

-- ── halál ──
local STREAKS = { [3] = 'ÖLŐGÉP', [5] = 'MEGÁLLÍTHATATLAN', [7] = 'TOMBOL', [10] = 'LEGENDA', [15] = 'ISTENI' }

RegisterNetEvent('hp:ffa:died', function(killerId, weapon, headshot)
    local src = source
    local victim = players[src]
    if not victim or paused then return end
    killerId = tonumber(killerId)
    local killer = killerId and killerId ~= src and players[killerId] or nil

    victim.deaths = victim.deaths + 1
    local lost = victim.streak
    victim.streak = 0
    addStat(src, 'deaths', 1)

    if killer then
        killer.kills = killer.kills + 1
        killer.streak = killer.streak + 1
        if killer.streak > killer.best then killer.best = killer.streak end
        addStat(killerId, 'kills', 1)
        addStat(killerId, 'best', killer.streak)
        toAll('hp:ffa:feed', { killer = killer.name, victim = victim.name, weapon = weapon, headshot = headshot and true or false, kind = 'kill' })
        TriggerClientEvent('hp:ffa:kill', killerId, { victim = victim.name, streak = killer.streak, headshot = headshot and true or false })
        local s = STREAKS[killer.streak]
        if s then toAll('hp:ffa:banner', { title = s, sub = ('%s – %d ölés egymás után'):format(killer.name, killer.streak), kind = 'streak' }) end
        if lost >= 3 then toAll('hp:ffa:feed', { text = ('%s megállította %s %d-es sorozatát'):format(killer.name, victim.name, lost), kind = 'info' }) end
        TriggerClientEvent('hp:ffa:killedBy', src, { killer = killer.name, weapon = weapon })
        if killer.kills >= C.killGoal then endRound() return end
    else
        toAll('hp:ffa:feed', { victim = victim.name, kind = 'suicide' })
        TriggerClientEvent('hp:ffa:killedBy', src, {})
    end
    sendState()
end)

-- ── parancsok ──
local function top(src)
    local list = {}
    local h = StartFindKvp('ffastat:')
    if h ~= -1 then
        while true do
            local k = FindKvp(h)
            if not k then break end
            local ok, d = pcall(json.decode, GetResourceKvpString(k) or '')
            if ok and type(d) == 'table' then list[#list + 1] = d end
        end
        EndFindKvp(h)
    end
    table.sort(list, function(a, b) return (a.kills or 0) > (b.kills or 0) end)
    if #list == 0 then msg(src, 'Még nincs FFA-eredmény.') return end
    msg(src, '— FFA örök ranglista —')
    for i = 1, math.min(10, #list) do
        local d = list[i]
        local kd = (d.kills or 0) / math.max(1, d.deaths or 0)
        msg(src, ('%d. %s – %d ölés, %d halál (K/D %.2f), legjobb sorozat %d, %d nyert kör')
            :format(i, d.name or '?', d.kills or 0, d.deaths or 0, kd, d.best or 0, d.wins or 0))
    end
end

RegisterCommand('ffa', function(src, args)
    if src == 0 then return end
    local sub = (args[1] or ''):lower()
    if sub == 'kilep' or sub == 'kilép' or sub == 'ki' then
        if players[src] then leave(src) else msg(src, 'Nem vagy az arénában.') end
    elseif sub == 'top' then
        top(src)
    elseif sub == '' or sub == 'be' then
        if players[src] then msg(src, 'Már az arénában vagy. Kilépés: /ffa kilep') return end
        TriggerClientEvent('hp:ffa:tryJoin', src)
    else
        msg(src, '/ffa – belépés | /ffa kilep – kilépés | /ffa top – ranglista')
    end
end, false)

-- a kliens ellenőrzi, hogy nincs-e körben / versenyen, aztán kéri a belépést
RegisterNetEvent('hp:ffa:join', function() join(source) end)

-- admin: újraéledési pontok
RegisterCommand('ffapont', function(src)
    if src == 0 then return end
    local c = GetEntityCoords(GetPlayerPed(src))
    local list, own = getSpawns()
    if not own then list = {} end
    list[#list + 1] = { x = math.floor(c.x * 10 + 0.5) / 10, y = math.floor(c.y * 10 + 0.5) / 10, z = math.floor(c.z * 10 + 0.5) / 10 }
    SetResourceKvp('ffa:spawns', json.encode(list))
    msg(src, ('Újraéledési pont hozzáadva (%d. pont). A saját pontok az alapok helyett lesznek.'):format(#list))
    for p in pairs(players) do TriggerClientEvent('hp:ffa:spawns', p, list) end
end, true)

RegisterCommand('ffapontok', function(src)
    DeleteResourceKvp('ffa:spawns')
    if src ~= 0 then msg(src, 'A saját újraéledési pontok törölve, újra az alapok vannak.') end
    for p in pairs(players) do TriggerClientEvent('hp:ffa:spawns', p, C.spawns) end
end, true)

-- más rendszereknek
function HP_FFAPlayers() return players end
function HP_FFARestart() if count() > 0 then paused = false; newRound() return true end return false end
