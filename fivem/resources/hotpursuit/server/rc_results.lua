-- RC Bandito verseny – szerver oldal
-- Örök ranglista: a legjobb teljes idő (rcstat:<license>.bestTime).

local function fmt(ms)
    if not ms or ms < 0 then ms = 0 end
    local s = math.floor(ms / 1000)
    return ('%d:%02d'):format(math.floor(s / 60), s % 60)
end

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 120, 220, 160 }, args = { 'RC verseny', text } })
end

-- ───────────── RC Bandito verseny ranglista (rcstat:<license>) ─────────────
local function keyRc(src)
    local lic = HP_License and HP_License(src)
    return lic and ('rcstat:' .. lic) or nil
end

RegisterNetEvent('hp:rc:finish', function(secs)
    local src = source
    secs = tonumber(secs) or 0
    local k = keyRc(src)
    if not k or secs <= 0 then return end
    local raw = GetResourceKvpString(k)
    local d = (raw and raw ~= '' and json.decode(raw)) or { bestTime = 0, runs = 0 }
    d.name = GetPlayerName(src) or d.name
    d.runs = (d.runs or 0) + 1
    if (d.bestTime or 0) == 0 or secs < d.bestTime then d.bestTime = secs end
    SetResourceKvp(k, json.encode(d))
    msg(src, ('Célba értél! Idő: %s'):format(fmt(secs)))
end)

RegisterNetEvent('hp:rc:top', function()
    local src = source
    local list = {}
    local h = StartFindKvp('rcstat:')
    if h ~= -1 then
        while true do
            local key = FindKvp(h)
            if not key then break end
            local ok, d = pcall(json.decode, GetResourceKvpString(key) or '')
            if ok and type(d) == 'table' and (d.bestTime or 0) > 0 then list[#list + 1] = d end
            if #list > 200 then break end
        end
        EndFindKvp(h)
    end
    if #list == 0 then msg(src, 'Még nincs RC verseny-eredmény. Légy te az első! /rcverseny') return end
    table.sort(list, function(a, b) return (a.bestTime or 0) < (b.bestTime or 0) end)
    msg(src, '— RC Bandito verseny ranglista —')
    for i = 1, math.min(10, #list) do
        local d = list[i]
        msg(src, ('%d. %s – %s (%d futás)'):format(i, d.name or '?', fmt(d.bestTime), d.runs or 0))
    end
end)
