-- Hot Pursuit – szerver oldal: csapatok, körök, pontozás

local state = 'lobby'   -- lobby | running
local round = nil
local players = {}      -- [src] = { team = 'racer'|'cop', car = szám }
local scores = {}       -- [src] = { name, points, busts, escapes }
local nextRoundToken = 0

local endRound, checkEnd

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 255, 190, 0 }, args = { 'Hot Pursuit', text } })
end

local function name(src)
    return GetPlayerName(src) or ('Játékos ' .. tostring(src))
end

local function getP(src)
    if not players[src] then players[src] = { team = 'racer', car = 1 } end
    return players[src]
end

local function score(src)
    if not scores[src] then scores[src] = { name = name(src), points = 0, busts = 0, escapes = 0 } end
    return scores[src]
end

local function carList(team)
    return team == 'cop' and Config.CopCars or Config.RacerCars
end

local function randomOffset(cx, cy, minD, maxD)
    local a = math.random() * math.pi * 2
    local d = math.random(minD, maxD)
    return cx + math.cos(a) * d, cy + math.sin(a) * d
end

local function racerCenter()
    if not round then return nil end
    local sx, sy, sz, n = 0.0, 0.0, 0.0, 0
    for src, r in pairs(round.racers) do
        if not r.busted then
            local ped = GetPlayerPed(src)
            if ped and ped ~= 0 then
                local c = GetEntityCoords(ped)
                sx, sy, sz, n = sx + c.x, sy + c.y, sz + c.z, n + 1
            end
        end
    end
    if n == 0 then return nil end
    return vector3(sx / n, sy / n, sz / n)
end

function HP_PursuitRunning() return state == 'running' end
function HP_GetRacerCar(src)
    local p = getP(src)
    return p.team == 'cop' and 1 or p.car
end

local function startRound()
    if state ~= 'lobby' then return false, 'Már megy egy kör. Leállítás: /stop' end
    if HP_RaceRunning and HP_RaceRunning() then return false, 'Verseny megy. Leállítás: /stop' end

    local racerIds, copIds = {}, {}
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        if getP(src).team == 'cop' then copIds[#copIds + 1] = src else racerIds[#racerIds + 1] = src end
    end
    if #racerIds == 0 then return false, 'Legalább egy versenyző kell. (/versenyzo)' end

    local area = Config.Areas[math.random(#Config.Areas)]
    local cx, cy = randomOffset(area.x, area.y, Config.CopSpawnMin, Config.CopSpawnMax)

    round = {
        racers = {}, cops = {},
        startedAt = os.time() + Config.CountdownSeconds,
        endsAt = os.time() + Config.CountdownSeconds + Config.RoundSeconds,
    }
    for _, src in ipairs(racerIds) do round.racers[src] = { busted = false }; score(src) end
    for _, src in ipairs(copIds) do round.cops[src] = true; score(src) end
    state = 'running'

    for i, src in ipairs(racerIds) do
        TriggerClientEvent('hp:roundStart', src, {
            role = 'racer', spawn = { x = area.x, y = area.y, z = area.z }, slot = i,
            car = getP(src).car, countdown = Config.CountdownSeconds, release = 0,
            duration = Config.RoundSeconds, racers = racerIds, cops = copIds,
        })
    end
    for i, src in ipairs(copIds) do
        TriggerClientEvent('hp:roundStart', src, {
            role = 'cop', spawn = { x = cx, y = cy, z = area.z }, slot = i,
            car = getP(src).car, countdown = Config.CountdownSeconds, release = Config.CopDelaySeconds,
            duration = Config.RoundSeconds, racers = racerIds, cops = copIds,
        })
    end

    msg(-1, ('Új kör! %d versenyző, %d rendőr. Helyszín: %s. Időtartam: %d perc.')
        :format(#racerIds, #copIds, area.name, math.floor(Config.RoundSeconds / 60)))
    msg(-1, 'Aki autóban ül, azzal az autóval indul (rendőr csak rendőrautóval).')
    return true
end

checkEnd = function()
    if state ~= 'running' or not round then return end
    for _, r in pairs(round.racers) do
        if not r.busted then return end
    end
    endRound('allbusted')
end

endRound = function(reason)
    if not round then return end
    local survivors = 0
    for src, r in pairs(round.racers) do
        if not r.busted and GetPlayerName(src) then
            survivors = survivors + 1
            local s = score(src)
            s.points = s.points + Config.RoundSeconds + Config.Points.Escape
            s.escapes = s.escapes + 1
            HP_Award(src, Config.RoundSeconds + Config.Points.Escape, { escapes = 1, rounds = 1 })
        end
    end
    local winner = survivors > 0 and 'racers' or 'cops'
    if reason == 'stop' then winner = 'none' end
    if winner == 'cops' then
        for src in pairs(round.cops) do
            local s = score(src)
            s.points = s.points + Config.Points.CopWin
            HP_Award(src, Config.Points.CopWin, { rounds = 1 })
        end
    end

    local board = {}
    for src, s in pairs(scores) do
        if GetPlayerName(src) then
            board[#board + 1] = { name = s.name, points = s.points, busts = s.busts, escapes = s.escapes }
        end
    end
    table.sort(board, function(a, b) return a.points > b.points end)

    round = nil
    state = 'lobby'
    TriggerClientEvent('hp:roundEnd', -1, { winner = winner, board = board, survivors = survivors })

    if winner == 'racers' then
        msg(-1, ('A VERSENYZŐK nyertek! %d versenyző megúszta.'):format(survivors))
    elseif winner == 'cops' then
        msg(-1, 'A RENDŐRÖK nyertek! Mindenkit elkaptak.')
    else
        msg(-1, 'A kört leállították.')
    end

    if Config.AutoNextRound and reason ~= 'stop' then
        nextRoundToken = nextRoundToken + 1
        local token = nextRoundToken
        msg(-1, ('Következő kör %d mp múlva. Csapatváltás: /rendor vagy /versenyzo, autó: /autok')
            :format(Config.BetweenRoundsSeconds))
    elseif reason ~= 'stop' then
        msg(-1, 'Új üldözés indítása: /uldozes')
        SetTimeout(Config.BetweenRoundsSeconds * 1000, function()
            if token ~= nextRoundToken or state ~= 'lobby' then return end
            local ok, err = startRound()
            if not ok then msg(-1, err) end
        end)
    end
end

-- ───────────── események ─────────────

RegisterNetEvent('hp:busted', function(copId, reason)
    local src = source
    if state ~= 'running' or not round then return end
    local r = round.racers[src]
    if not r or r.busted then return end
    r.busted = true

    local survived = math.max(0, os.time() - round.startedAt)
    local s = score(src)
    s.points = s.points + survived
    HP_Award(src, survived, { rounds = 1 })

    copId = tonumber(copId)
    if reason == 'bust' and copId and round.cops[copId] then
        local cs = score(copId)
        cs.points = cs.points + Config.Points.Bust
        cs.busts = cs.busts + 1
        HP_Award(copId, Config.Points.Bust, { busts = 1 })
        msg(-1, ('%s ELKAPTA: %s! (%d mp-et bírt)'):format(name(copId), name(src), survived))
    elseif reason == 'wrecked' then
        msg(-1, ('%s összetörte az autóját, kiesett. (%d mp)'):format(name(src), survived))
    else
        msg(-1, ('%s kiesett. (%d mp)'):format(name(src), survived))
    end

    TriggerClientEvent('hp:racerOut', -1, src)
    checkEnd()
end)

RegisterNetEvent('hp:copRespawn', function()
    local src = source
    if state ~= 'running' or not round or not round.cops[src] then
        TriggerClientEvent('hp:copRespawnAt', src, nil)
        return
    end
    local c = racerCenter()
    if not c then
        TriggerClientEvent('hp:copRespawnAt', src, nil)
        return
    end
    local x, y = randomOffset(c.x, c.y, Config.CopRespawnMin, Config.CopRespawnMax)
    TriggerClientEvent('hp:copRespawnAt', src, { x = x, y = y, z = c.z, car = getP(src).car })
end)

AddEventHandler('playerDropped', function()
    local src = source
    players[src] = nil
    if round then
        round.racers[src] = nil
        round.cops[src] = nil
        checkEnd()
    end
end)

-- Versenyzők helye a rendőröknek, időnként
CreateThread(function()
    while true do
        Wait(Config.PingSeconds * 1000)
        if state == 'running' and round and os.time() >= round.startedAt then
            local list = {}
            for src, r in pairs(round.racers) do
                if not r.busted then
                    local ped = GetPlayerPed(src)
                    if ped and ped ~= 0 then
                        local c = GetEntityCoords(ped)
                        list[#list + 1] = { x = c.x, y = c.y, z = c.z, name = name(src) }
                    end
                end
            end
            for src in pairs(round.cops) do TriggerClientEvent('hp:ping', src, list) end
        end
    end
end)

-- Idő lejárta
CreateThread(function()
    while true do
        Wait(500)
        if state == 'running' and round and os.time() >= round.endsAt then endRound('time') end
    end
end)

-- ───────────── parancsok ─────────────

local function listCars(src)
    local p = getP(src)
    msg(src, p.team == 'cop' and 'Rendőrautók:' or 'Versenyautók:')
    for i, c in ipairs(carList(p.team)) do
        msg(src, ('%d. %s%s'):format(i, c.label, i == p.car and '   <- kiválasztva' or ''))
    end
    msg(src, 'Választás: /auto <szám>   Kipróbálás (körön kívül): /teszt <szám>')
end

RegisterCommand('rendor', function(src)
    if src == 0 then return end
    local p = getP(src)
    p.team, p.car = 'cop', 1
    msg(src, 'Mostantól RENDŐR vagy (a következő körtől). Autók: /autok')
end, false)

RegisterCommand('versenyzo', function(src)
    if src == 0 then return end
    local p = getP(src)
    p.team, p.car = 'racer', 1
    msg(src, 'Mostantól VERSENYZŐ vagy (a következő körtől). Autók: /autok')
end, false)

RegisterCommand('autok', function(src)
    if src == 0 then return end
    listCars(src)
end, false)

RegisterCommand('auto', function(src, args)
    if src == 0 then return end
    local p = getP(src)
    local list = carList(p.team)
    local n = tonumber(args[1])
    if not n or not list[n] then
        msg(src, 'Hibás szám. Lista: /autok')
        return
    end
    p.car = n
    msg(src, ('Kiválasztva: %s (a következő körtől).'):format(list[n].label))
end, false)

local function startCmd(src)
    nextRoundToken = nextRoundToken + 1
    local ok, err = startRound()
    if not ok and src ~= 0 then msg(src, err) end
end
RegisterCommand('uldozes', startCmd, false)
RegisterCommand('start', startCmd, false)

RegisterCommand('stop', function(src)
    if state == 'running' then
        nextRoundToken = nextRoundToken + 1
        endRound('stop')
    elseif HP_StopRace and HP_StopRace() then
        return
    elseif src ~= 0 then
        msg(src, 'Nincs futó kör vagy verseny.')
    end
end, false)

RegisterCommand('pont', function(src)
    if src == 0 then return end
    local board = {}
    for id, s in pairs(scores) do
        if GetPlayerName(id) then board[#board + 1] = s end
    end
    table.sort(board, function(a, b) return a.points > b.points end)
    msg(src, 'Pontok:')
    for i, s in ipairs(board) do
        msg(src, ('%d. %s – %d pont (elkapás: %d, megúszás: %d)'):format(i, s.name, s.points, s.busts, s.escapes))
    end
end, false)

RegisterCommand('hp', function(src)
    if src == 0 then return end
    msg(src, '/versenyzo vagy /rendor – csapatválasztás')
    msg(src, '/autok – autólista,  /auto <szám> – választás,  /teszt <szám> – kipróbálás körön kívül')
    msg(src, '/uldozes – üldözés (kör) indítása,  /stop – leállítás,  /pont – eredmények')
    msg(src, '/karakter – karakterkészítő,  /garazs – autók lehívása a saját tuningoddal')
    msg(src, '/idojaras nap | eso | ... – időjárás mindenkinél')
    msg(src, '/toplista – örök ranglista,  /traffipax – traffipax-rekordok')
    msg(src, '/palyak – pályák,  /verseny <név> – verseny,  /palya uj <név> – pályaépítés')
    msg(src, '/dv, /car <modell>, /fix, /flip, /tpm, /heal – körön kívül')
    msg(src, 'Tuning: állj be autóval egy tuning-telepre (rózsaszín ikon a térképen), majd E')
end, false)

-- csapat lekérdezése a /teszt parancshoz
RegisterNetEvent('hp:whoami', function()
    local src = source
    TriggerClientEvent('hp:youare', src, getP(src).team, state == 'running' and round ~= nil
        and (round.racers[src] ~= nil or round.cops[src] ~= nil))
end)

-- ───────────── tuning mentése (játékosonként, autótípusonként) ─────────────

local function license(src)
    for _, id in ipairs(GetPlayerIdentifiers(src)) do
        if id:sub(1, 8) == 'license:' then return id:sub(9) end
    end
    return nil
end

RegisterNetEvent('hp:tunes:get', function()
    local src = source
    local lic = license(src)
    local all = {}
    if lic then
        local prefix = 'tune:' .. lic .. ':'
        local h = StartFindKvp(prefix)
        if h ~= -1 then
            while true do
                local k = FindKvp(h)
                if not k then break end
                local ok, data = pcall(json.decode, GetResourceKvpString(k) or '')
                if ok and type(data) == 'table' then all[k:sub(#prefix + 1)] = data end
            end
            EndFindKvp(h)
        end
    end
    TriggerClientEvent('hp:tunes:all', src, all)
end)

RegisterNetEvent('hp:tunes:save', function(key, t)
    local src = source
    local lic = license(src)
    if not lic or type(key) ~= 'string' or #key > 20 or type(t) ~= 'table' then return end
    local enc = json.encode(t)
    if #enc > 4000 then return end
    SetResourceKvp('tune:' .. lic .. ':' .. key, enc)
end)

-- ───────────── időjárás (mindenkinél ugyanaz) ─────────────

local WEATHERS = {
    nap = 'EXTRASUNNY', tiszta = 'CLEAR', felhos = 'CLOUDS', borus = 'OVERCAST',
    kod = 'FOGGY', eso = 'RAIN', vihar = 'THUNDER', ho = 'XMAS',
}
-- a /idojaras-sal beállított időjárás restart után is megmarad
local currentWeather = GetResourceKvpString('weather') or Config.Weather or 'EXTRASUNNY'

RegisterNetEvent('hp:weather:get', function()
    TriggerClientEvent('hp:weather:set', source, currentWeather)
end)

RegisterCommand('idojaras', function(src, args)
    local w = WEATHERS[(args[1] or ''):lower()]
    if not w then
        if src ~= 0 then msg(src, 'Használat: /idojaras nap | tiszta | felhos | borus | kod | eso | vihar | ho') end
        return
    end
    currentWeather = w
    SetResourceKvp('weather', w)
    TriggerClientEvent('hp:weather:set', -1, w)
    msg(-1, ('Időjárás átállítva: %s'):format(args[1]:lower()))
end, false)
