-- Örök ranglista, traffipaxok, sprintverseny-pályák és versenyek

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 255, 190, 0 }, args = { 'Hot Pursuit', text } })
end

function HP_License(src)
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id:sub(1, 8) == 'license:' then return id:sub(9) end
    end
    return nil
end

local function kvpGet(key)
    local raw = GetResourceKvpString(key)
    if not raw or raw == '' then return nil end
    local ok, d = pcall(json.decode, raw)
    if ok and type(d) == 'table' then return d end
    return nil
end

local function kvpAll(prefix)
    local out = {}
    local h = StartFindKvp(prefix)
    if h ~= -1 then
        while true do
            local k = FindKvp(h)
            if not k then break end
            local d = kvpGet(k)
            if d then out[#out + 1] = { key = k, data = d } end
        end
        EndFindKvp(h)
    end
    return out
end

local function fmtTime(ms)
    ms = math.floor(ms)
    return ('%d:%02d.%03d'):format(ms // 60000, (ms // 1000) % 60, ms % 1000)
end

-- ───────────── örök ranglista ─────────────

function HP_Award(src, pts, fields)
    local lic = HP_License(src)
    if not lic then return end
    local key = 'score:' .. lic
    local d = kvpGet(key) or { points = 0 }
    d.name = GetPlayerName(src) or d.name or '?'
    d.points = (d.points or 0) + (pts or 0)
    for k, v in pairs(fields or {}) do d[k] = (d[k] or 0) + v end
    SetResourceKvp(key, json.encode(d))
end

RegisterCommand('toplista', function(src)
    local list = {}
    for _, e in ipairs(kvpAll('score:')) do list[#list + 1] = e.data end
    table.sort(list, function(a, b) return (a.points or 0) > (b.points or 0) end)
    if src == 0 then print('Örök ranglista:') else msg(src, 'ÖRÖK RANGLISTA (összes pont):') end
    if #list == 0 then
        if src ~= 0 then msg(src, 'Még nincs adat.') end
        return
    end
    for i = 1, math.min(10, #list) do
        local d = list[i]
        local line = ('%d. %s – %d pont  (elkapás: %d, megúszás: %d, versenygyőzelem: %d)')
            :format(i, d.name or '?', d.points or 0, d.busts or 0, d.escapes or 0, d.wins or 0)
        if src == 0 then print(line) else msg(src, line) end
    end
end, false)

-- ───────────── traffipax ─────────────

RegisterNetEvent('hp:cam', function(id, kmh)
    local src = source
    id, kmh = tonumber(id), tonumber(kmh)
    if not id or not kmh or not Config.SpeedCams[id] or kmh < 0 or kmh > 600 then return end
    kmh = math.floor(kmh)
    local cam = Config.SpeedCams[id]
    local key = 'cam:' .. id
    local rec = kvpGet(key)
    local name = GetPlayerName(src) or '?'
    if not rec or kmh > (rec.kmh or 0) then
        SetResourceKvp(key, json.encode({ name = name, kmh = kmh }))
        if rec then
            msg(-1, ('TRAFFIPAX-REKORD! %s: %d km/h – %s (előző: %d km/h, %s)'):format(name, kmh, cam.name, rec.kmh, rec.name))
        else
            msg(-1, ('TRAFFIPAX-REKORD! %s: %d km/h – %s'):format(name, kmh, cam.name))
        end
        TriggerClientEvent('hp:camResult', src, id, kmh, kmh, name, true)
    else
        TriggerClientEvent('hp:camResult', src, id, kmh, rec.kmh, rec.name, false)
    end
end)

RegisterCommand('traffipax', function(src)
    if src == 0 then return end
    msg(src, 'TRAFFIPAX-REKORDOK:')
    for i, cam in ipairs(Config.SpeedCams) do
        local rec = kvpGet('cam:' .. i)
        msg(src, ('%s: %s'):format(cam.name, rec and ('%d km/h – %s'):format(rec.kmh, rec.name) or 'még nincs'))
    end
end, false)

-- ───────────── pályák ─────────────

local function trackKey(name) return 'track:' .. name:lower() end

RegisterNetEvent('hp:trackSave', function(name, cps)
    local src = source
    if type(name) ~= 'string' or not name:match('^[%w_%-]+$') or #name > 24 then
        msg(src, 'Hibás pályanév. Csak betű, szám, _ és - lehet benne (szóköz és ékezet nem), max. 24 karakter.')
        return
    end
    if type(cps) ~= 'table' or #cps < 2 or #cps > 80 then
        msg(src, 'Egy pályához legalább 2 checkpoint kell (rajt és cél).')
        return
    end
    local clean = {}
    for i, c in ipairs(cps) do
        local x, y, z = tonumber(c.x), tonumber(c.y), tonumber(c.z)
        if not x or not y or not z then return end
        clean[i] = { x = x, y = y, z = z }
    end
    SetResourceKvp(trackKey(name), json.encode({ name = name, author = GetPlayerName(src) or '?', cps = clean }))
    msg(-1, ('Új pálya: %s (%d checkpoint, készítette: %s). Indítás: /verseny %s')
        :format(name, #clean, GetPlayerName(src) or '?', name))
end)

RegisterCommand('palyak', function(src)
    if src == 0 then return end
    local list = kvpAll('track:')
    if #list == 0 then msg(src, 'Még nincs pálya. Készíts egyet: /palya uj <név>') return end
    msg(src, 'PÁLYÁK:')
    for _, e in ipairs(list) do
        local t = e.data
        local best = kvpGet('trackbest:' .. t.name:lower())
        msg(src, ('%s – %d checkpoint, készítette: %s%s'):format(t.name, #t.cps, t.author or '?',
            best and (' | rekord: %s (%s)'):format(fmtTime(best.ms), best.player) or ''))
    end
    msg(src, 'Indítás: /verseny <név>')
end, false)

RegisterCommand('palyatorles', function(src, args)
    local name = args[1]
    if not name or not kvpGet(trackKey(name)) then
        if src ~= 0 then msg(src, 'Nincs ilyen pálya. Lista: /palyak') end
        return
    end
    DeleteResourceKvp(trackKey(name))
    DeleteResourceKvp('trackbest:' .. name:lower())
    msg(-1, ('Pálya törölve: %s'):format(name))
end, false)

-- ───────────── verseny ─────────────

local race = nil
local raceToken = 0

function HP_RaceRunning() return race ~= nil end

local function endRace(reason)
    if not race then return end
    local r = race
    race = nil
    local results = {}
    for i, res in ipairs(r.results) do
        results[i] = { name = res.name, time = fmtTime(res.ms) }
    end
    if #r.results > 0 then
        local w = r.results[1]
        local key = 'trackbest:' .. r.name:lower()
        local best = kvpGet(key)
        if not best or w.ms < best.ms then
            SetResourceKvp(key, json.encode({ player = w.name, ms = w.ms }))
            msg(-1, ('PÁLYAREKORD a(z) %s pályán: %s – %s'):format(r.name, w.name, fmtTime(w.ms)))
        end
    end
    TriggerClientEvent('hp:raceEnd', -1, { name = r.name, results = results, reason = reason })
    if reason == 'stop' then msg(-1, 'A versenyt leállították.') end
end

function HP_StopRace()
    if race then endRace('stop') return true end
    return false
end

RegisterCommand('verseny', function(src, args)
    local name = args[1]
    if not name then
        if src ~= 0 then msg(src, 'Használat: /verseny <pályanév>   Pályák: /palyak') end
        return
    end
    if HP_PursuitRunning and HP_PursuitRunning() then
        if src ~= 0 then msg(src, 'Üldözés közben nem lehet versenyt indítani.') end
        return
    end
    if race then
        if src ~= 0 then msg(src, 'Már megy egy verseny. Leállítás: /stop') end
        return
    end
    local t = kvpGet(trackKey(name))
    if not t then
        if src ~= 0 then msg(src, 'Nincs ilyen pálya. Lista: /palyak') end
        return
    end
    raceToken = raceToken + 1
    local token = raceToken
    race = { name = t.name, players = {}, results = {} }
    local i = 0
    for _, id in ipairs(GetPlayers()) do
        local p = tonumber(id)
        i = i + 1
        race.players[p] = { done = false }
        TriggerClientEvent('hp:raceStart', p, {
            name = t.name, cps = t.cps, slot = i,
            car = HP_GetRacerCar and HP_GetRacerCar(p) or 1,
            countdown = Config.RaceCountdown,
        })
    end
    local best = kvpGet('trackbest:' .. t.name:lower())
    msg(-1, ('VERSENY: %s – %d checkpoint, %d induló.%s')
        :format(t.name, #t.cps, i, best and (' Pályarekord: %s (%s)'):format(fmtTime(best.ms), best.player) or ''))
    SetTimeout((Config.RaceTimeout + Config.RaceCountdown) * 1000, function()
        if race and token == raceToken then endRace('timeout') end
    end)
end, false)

local function checkRaceDone()
    if not race then return end
    for _, p in pairs(race.players) do
        if not p.done then return end
    end
    endRace('done')
end

RegisterNetEvent('hp:raceFinish', function(ms)
    local src = source
    ms = tonumber(ms)
    if not race or not race.players[src] or race.players[src].done or not ms or ms < 1000 then return end
    race.players[src].done = true
    local name = GetPlayerName(src) or '?'
    race.results[#race.results + 1] = { name = name, ms = ms }
    local pos = #race.results
    local pts = (Config.RacePoints[pos] or 0) + Config.RaceFinishPoints
    HP_Award(src, pts, { races = 1, wins = pos == 1 and 1 or 0 })
    msg(-1, ('%d. hely: %s – %s (+%d pont)'):format(pos, name, fmtTime(ms), pts))
    checkRaceDone()
end)

RegisterNetEvent('hp:raceQuit', function()
    local src = source
    if race and race.players[src] and not race.players[src].done then
        race.players[src].done = true
        msg(-1, ('%s kiszállt a versenyből.'):format(GetPlayerName(src) or '?'))
        checkRaceDone()
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    if race and race.players[src] then
        race.players[src] = nil
        checkRaceDone()
    end
end)
