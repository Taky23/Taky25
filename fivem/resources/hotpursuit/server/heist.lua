-- =====================================================================
--  server/heist.lua – Bankrablás állapotgép (szerver oldal)
-- =====================================================================
--  Felelős: validálás, kassza-számítás (accrual), függő zsákmány,
--  kifizetés CSAK sikeres menekülésnél, hírnév (rep), cooldown, ranglista.
--  A fegyveres NPC-ket (őr/zsaru) a kliens kezeli; a szerver a pénzről dönt.

if not (Config.Heist and Config.Heist.enabled) then return end

local HE = Config.Heist

-- ───────────── KVP segédek (mint extras.lua) ─────────────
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

local function now() return os.time() end
local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end

local function msg(target, text)
    TriggerClientEvent('chat:addMessage', target, { color = { 255, 190, 0 }, args = { 'Rablás', text } })
end

-- ───────────── bank keresés / állapot ─────────────
local function bankByKey(k)
    for _, b in ipairs(HE.banks) do if b.key == k then return b end end
    return nil
end

-- A bank állandó állapota KVP-ben (túléli az újraindítást).
--   hbank:<key> = { lastRob = epoch, cdUntil = epoch }
local function bankState(key)
    return kvpGet('hbank:' .. key) or { lastRob = 0, cdUntil = 0 }
end
local function saveBankState(key, st)
    SetResourceKvp('hbank:' .. key, json.encode(st))
end

-- A kassza jelenlegi nagysága: base + óránkénti feltöltődés, max-ig.
local function bankPot(bank)
    local st = bankState(bank.key)
    local c = bank.cash
    if (st.lastRob or 0) == 0 then return c.max end  -- sosem rabolták → tele
    local hrs = (now() - st.lastRob) / 3600.0
    local pot = (c.base or 0) + (c.accrualPerHour or 0) * hrs
    return math.floor(clamp(pot, c.base or 0, c.max or (c.base or 0)))
end

local function bankCdLeft(bank)
    local st = bankState(bank.key)
    local left = (st.cdUntil or 0) - now()
    return left > 0 and left or 0
end

-- ───────────── hírnév (rep) + ranglista ─────────────
--   hrep:<lic>  = { rep, name }
--   hbest:<lic> = { amount, name, bank }
local function getRep(lic)
    local d = kvpGet('hrep:' .. lic)
    return (d and d.rep) or 0
end
local function addRep(src, lic, n)
    local d = kvpGet('hrep:' .. lic) or { rep = 0 }
    d.rep = (d.rep or 0) + n
    d.name = GetPlayerName(src) or d.name or '?'
    SetResourceKvp('hrep:' .. lic, json.encode(d))
    return d.rep
end
local function noteBest(src, lic, amount, bankLabel)
    local d = kvpGet('hbest:' .. lic) or { amount = 0 }
    if amount > (d.amount or 0) then
        d.amount = amount
        d.name = GetPlayerName(src) or '?'
        d.bank = bankLabel
        SetResourceKvp('hbest:' .. lic, json.encode(d))
    end
end
local function repTierName(rep)
    local name = '—'
    for _, t in ipairs(HE.repTiers or {}) do
        if rep >= t.rep then name = t.name end
    end
    return name
end

-- ───────────── aktív rablások ─────────────
local active = {}   -- active[lic] = { ... }
local busy   = {}   -- busy[key] = lic (épp valaki rabolja)

local function clearActive(lic)
    local a = active[lic]
    if a then busy[a.bank.key] = nil end
    active[lic] = nil
end

-- az összes bank állapotát elküldi egy kliensnek (blip/HUD frissítés)
local function sendStates(target)
    local out = {}
    for _, b in ipairs(HE.banks) do
        out[b.key] = {
            cdLeft  = bankCdLeft(b),
            repReq  = b.repReq or 0,
            potNow  = bankPot(b),
            busy    = busy[b.key] ~= nil,
        }
    end
    TriggerClientEvent('hp:heist:states', target, out)
end

RegisterNetEvent('hp:heist:states:get', function() sendStates(source) end)

-- ───────────── rablás indítása ─────────────
RegisterNetEvent('hp:heist:start', function(bankKey)
    local src = source
    local lic = HP_License(src)
    if not lic then return end
    local bank = bankByKey(bankKey)
    if not bank then return end

    if active[lic] then return msg(src, 'Már egy rablás kellős közepén vagy.') end
    if HP_PursuitRunning and HP_PursuitRunning() then
        return msg(src, 'Üldözés közben nem tudsz bankot rabolni.')
    end
    if busy[bank.key] then return msg(src, 'Ezt a bankot épp valaki más rabolja.') end

    local rep = getRep(lic)
    if rep < (bank.repReq or 0) then
        return msg(src, ('Nincs elég hírneved. Kell: %d (neked: %d). Kezdd kisebb bankkal!'):format(bank.repReq or 0, rep))
    end
    local cd = bankCdLeft(bank)
    if cd > 0 then
        return msg(src, ('Ez a bank még zárva (kassza feltöltődik): %d:%02d múlva.'):format(cd // 60, cd % 60))
    end

    local pot = bankPot(bank)
    local depCount = (bank.deposits and (bank.deposits.points and #bank.deposits.points or bank.deposits.count)) or 0
    local vaultShare = (bank.cash.vaultShare or 0.5)
    local depShareEach = depCount > 0 and ((pot * (1.0 - vaultShare)) / depCount) or 0

    busy[bank.key] = lic
    active[lic] = {
        bank = bank, startedAt = now(),
        deadline = now() + (bank.alarmSec or 240),
        pot = pot, vaultShare = vaultShare, depShareEach = depShareEach, depCount = depCount,
        cracked = { vault = false, dep = {} }, crackedCount = 0,
        pending = 0, escaped = false,
    }

    -- riadó: ha a határidőig nem jutottál ki, a meló bukik
    local started = active[lic].startedAt
    SetTimeout((bank.alarmSec or 240) * 1000 + 500, function()
        local a = active[lic]
        if a and a.startedAt == started and not a.escaped then
            local b = a.bank
            clearActive(lic)
            local st = bankState(b.key)
            st.cdUntil = now() + math.floor((b.cooldownSec or 1800) * 0.4)
            saveBankState(b.key, st)
            TriggerClientEvent('hp:heist:done', src, { success = false, reason = 'timeout' })
            sendStates(-1)
        end
    end)

    TriggerClientEvent('hp:heist:begin', src, {
        key = bank.key, label = bank.label,
        deadline = bank.alarmSec or 240,
        potPreview = pot,
    })
    msg(src, ('RABLÁS INDUL: %s · Becsült kassza: ~%d $ · Likvidáld az őröket, törd fel a széfeket, majd MENEKÜLJ!'):format(bank.label, pot))
    sendStates(-1)
end)

-- ───────────── egység feltörve (széf / páncélterem) ─────────────
--  unit: 'vault'  vagy  { dep = <index> }
RegisterNetEvent('hp:heist:crack', function(unit)
    local src = source
    local lic = HP_License(src)
    if not lic then return end
    local a = active[lic]
    if not a then return end
    if a.escaped then return end
    if now() > a.deadline then return end

    local gain = 0
    if unit == 'vault' then
        if a.cracked.vault then return end
        a.cracked.vault = true
        gain = math.floor(a.pot * a.vaultShare)
    elseif type(unit) == 'table' and type(unit.dep) == 'number' then
        local idx = unit.dep
        if idx < 1 or idx > a.depCount then return end
        if a.cracked.dep[idx] then return end
        a.cracked.dep[idx] = true
        gain = math.floor(a.depShareEach)
    else
        return
    end

    a.crackedCount = a.crackedCount + 1
    a.pending = a.pending + gain
    local total = a.depCount + 1  -- széfek + páncélterem
    TriggerClientEvent('hp:heist:progress', src, {
        pending = a.pending, gain = gain,
        crackedCount = a.crackedCount, total = total,
        allDone = (a.crackedCount >= total),
    })
    msg(src, ('Feltörve! +%d $ a zsákba (függőben: %d $). MENEKÜLJ a kijelölt ponthoz!'):format(gain, a.pending))
end)

-- ───────────── menekülés (kifizetés) ─────────────
RegisterNetEvent('hp:heist:escape', function(teamCount)
    local src = source
    local lic = HP_License(src)
    if not lic then return end
    local a = active[lic]
    if not a then return end
    if a.escaped then return end
    if a.pending <= 0 then return msg(src, 'Nincs mit elvinni – előbb törj fel legalább egy széfet.') end

    a.escaped = true
    local bank = a.bank

    local team = clamp(math.floor(tonumber(teamCount) or 0), 0, HE.teamMax or 0)
    local mult = 1.0 + (HE.teamBonus or 0) * team
    local payout = math.floor(a.pending * mult)

    -- bank cooldownra + kassza nullázódik (lastRob = most)
    local st = bankState(bank.key)
    st.lastRob = now()
    st.cdUntil = now() + (bank.cooldownSec or 1800)
    saveBankState(bank.key, st)
    clearActive(lic)

    HP_GiveMoney(src, payout)
    local repTotal = addRep(src, lic, bank.repReward or 0)
    noteBest(src, lic, payout, bank.label)
    if HP_Award then HP_Award(src, 20, { heists = 1 }) end

    TriggerClientEvent('hp:heist:done', src, {
        success = true, payout = payout, base = a.pending,
        team = team, rep = bank.repReward or 0, repTotal = repTotal,
        repTier = repTierName(repTotal),
    })
    local teamTxt = team > 0 and (' (csapat-bónusz ×%.2f)'):format(mult) or ''
    msg(src, ('MEGVAN! Kifizetés: %d $%s · +%d hírnév (összes: %d · %s)'):format(payout, teamTxt, bank.repReward or 0, repTotal, repTierName(repTotal)))
    sendStates(-1)
end)

-- ───────────── megszakítás (halál / lelépés / feladás) ─────────────
RegisterNetEvent('hp:heist:abort', function(reason)
    local src = source
    local lic = HP_License(src)
    if not lic then return end
    local a = active[lic]
    if not a or a.escaped then return end
    local bank = a.bank
    clearActive(lic)
    local st = bankState(bank.key)
    st.cdUntil = now() + math.floor((bank.cooldownSec or 1800) * 0.4)
    saveBankState(bank.key, st)
    TriggerClientEvent('hp:heist:done', src, { success = false, reason = reason or 'abort' })
    if (a.pending or 0) > 0 then
        msg(src, ('Elszúrtad – a %d $ függő zsákmány ODAVESZETT. Legközelebb jobban!'):format(a.pending))
    end
    sendStates(-1)
end)

AddEventHandler('playerDropped', function()
    local lic = HP_License(source)
    if lic and active[lic] then
        local a = active[lic]
        local st = bankState(a.bank.key)
        st.cdUntil = now() + math.floor((a.bank.cooldownSec or 1800) * 0.4)
        saveBankState(a.bank.key, st)
        clearActive(lic)
        sendStates(-1)
    end
end)

-- ───────────── parancsok ─────────────
RegisterCommand('rablas', function(src)
    if src == 0 then return end
    local lic = HP_License(src)
    if not lic then return end
    local rep = getRep(lic)
    msg(src, ('Hírneved: %d (%s). Elérhető bankok:'):format(rep, repTierName(rep)))
    for _, b in ipairs(HE.banks) do
        local cd = bankCdLeft(b)
        local state
        if rep < (b.repReq or 0) then
            state = ('🔒 zárva – kell %d hírnév'):format(b.repReq or 0)
        elseif cd > 0 then
            state = ('⏳ feltöltődik – %d:%02d'):format(cd // 60, cd % 60)
        elseif busy[b.key] then
            state = '🚨 épp rabolják'
        else
            state = ('✅ nyitva – kassza ~%d $'):format(bankPot(b))
        end
        msg(src, ('  • %s [T%d]: %s'):format(b.label, b.tier or 1, state))
    end
end, false)

RegisterCommand('rablastop', function(src)
    if src == 0 then return end
    local list = {}
    for _, e in ipairs(kvpAll('hbest:')) do list[#list + 1] = e.data end
    table.sort(list, function(x, y) return (x.amount or 0) > (y.amount or 0) end)
    msg(src, '─── Legnagyobb bankrablások ───')
    for i = 1, math.min(10, #list) do
        local e = list[i]
        msg(src, ('%d. %s – %d $ (%s)'):format(i, e.name or '?', e.amount or 0, e.bank or '?'))
    end
    if #list == 0 then msg(src, 'Még senki sem rabolt sikeresen. Legyél te az első!') end
end, false)

-- ───────────── admin: bank-cooldownok nullázása (teszthez) ─────────────
local function normLic(l)
    if not l then return nil end
    l = tostring(l)
    if l:sub(1, 8) == 'license:' then l = l:sub(9) end
    return l
end
local function licWhitelisted(src)
    local mine = normLic(HP_License(src))
    if not mine then return false end
    for _, l in ipairs(HE.adminLicenses or {}) do
        if normLic(l) == mine then return true end
    end
    return false
end
local function isAdmin(src)
    if not (src and src > 0) then return false end
    return IsPlayerAceAllowed(src, 'command') or IsPlayerAceAllowed(src, 'hotpursuit.admin') or licWhitelisted(src)
end

RegisterCommand('mylicense', function(src)
    if src == 0 then return print('[heist] konzolból nincs licensz.') end
    local l = HP_License(src)
    msg(src, 'A te licenszed: ' .. (l or 'ismeretlen'))
    print('[heist] /mylicense -> ' .. tostring(l))
end, false)

RegisterCommand('rablasreset', function(src)
    if src ~= 0 and not isAdmin(src) then
        local l = HP_License(src)
        msg(src, 'Nincs jogod ehhez. A licenszed: ' .. (l or 'ismeretlen'))
        msg(src, 'Tedd be a config.lua Config.Heist.adminLicenses listájába, majd restart hotpursuit.')
        return
    end
    for _, b in ipairs(HE.banks) do
        DeleteResourceKvp('hbank:' .. b.key)
        busy[b.key] = nil
    end
    active = {}
    sendStates(-1)
    if src ~= 0 then msg(src, 'Minden bank cooldownja nullázva, kassza feltöltve. Rabolható!') end
    print('[heist] bank cooldownok nullázva (rablasreset)')
end, false)
