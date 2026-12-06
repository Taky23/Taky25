-- Külső tuning (fényezés, felnik, karosszéria, neon, xenon…) – teljesítményhez nem nyúl.
-- A tuning autótípusonként a szerveren mentődik, és lehíváskor magától rákerül az autóra.

HPTunes = {}   -- [modell-hash szövegként] = tuning tábla

local PAINT_TYPES = { 'Normál', 'Metál', 'Gyöngyház', 'Matt', 'Fém', 'Króm' }
local COLORS = {
    { 'Fekete', 10, 10, 10 },       { 'Fehér', 240, 240, 240 },   { 'Ezüst', 170, 170, 175 },
    { 'Grafit', 60, 60, 65 },       { 'Piros', 200, 15, 20 },     { 'Bordó', 110, 10, 20 },
    { 'Narancs', 255, 110, 0 },     { 'Sárga', 255, 205, 0 },     { 'Arany', 212, 175, 55 },
    { 'Lime', 140, 230, 30 },       { 'Zöld', 20, 130, 50 },      { 'Neonzöld', 57, 255, 20 },
    { 'Türkiz', 0, 190, 180 },      { 'Világoskék', 70, 160, 255 }, { 'Kék', 20, 60, 200 },
    { 'Sötétkék', 10, 20, 70 },     { 'Lila', 110, 40, 170 },     { 'Rózsaszín', 255, 60, 160 },
    { 'Barna', 90, 55, 30 },        { 'Bézs', 200, 180, 140 },
}
local WHEEL_TYPES = { { 0, 'Sport' }, { 1, 'Muscle' }, { 2, 'Lowrider' }, { 3, 'SUV' }, { 4, 'Terep' }, { 5, 'Tuner' }, { 7, 'Prémium' },
    { 8, "Benny's eredeti" }, { 9, "Benny's egyedi" }, { 10, 'Open Wheel' }, { 11, 'Utcai' }, { 12, 'Pálya' } }
local WHEEL_COLORS = { { 0, 'Fekete' }, { 120, 'Króm' }, { 111, 'Fehér' }, { 4, 'Ezüst' }, { 27, 'Piros' }, { 64, 'Kék' }, { 37, 'Arany' }, { 92, 'Lime' } }
local TINTS = { { 0, 'Nincs' }, { 3, 'Világos füst' }, { 2, 'Sötét füst' }, { 5, 'Limuzin' }, { 1, 'Teljesen fekete' } }
local XENON = { { -2, 'Ki' }, { -1, 'Fehér' }, { 1, 'Kék' }, { 2, 'Elektromos kék' }, { 3, 'Menta' }, { 4, 'Lime' },
    { 5, 'Sárga' }, { 6, 'Arany' }, { 7, 'Narancs' }, { 8, 'Piros' }, { 10, 'Rózsaszín' }, { 11, 'Lila' }, { 12, 'Feketefény' } }
local PLATES = { { 0, 'Kék-fehér' }, { 1, 'Sárga-fekete' }, { 2, 'Sárga-kék' }, { 3, 'Fehér' }, { 4, 'Fehér 2' }, { 5, 'Yankton' } }
local BODY_MODS = {
    { 0, 'Spoiler' }, { 1, 'Első lökhárító' }, { 2, 'Hátsó lökhárító' }, { 3, 'Küszöb' }, { 4, 'Kipufogó' },
    { 6, 'Hűtőrács' }, { 7, 'Motorháztető' }, { 8, 'Sárvédő' }, { 10, 'Tető' }, { 48, 'Matrica' },
}

local function getMod(t, modType)
    for _, m in ipairs(t.mods or {}) do if m[1] == modType then return m[2] end end
    return -1
end

local function setMod(t, modType, v)
    t.mods = t.mods or {}
    for _, m in ipairs(t.mods) do
        if m[1] == modType then m[2] = v return end
    end
    t.mods[#t.mods + 1] = { modType, v }
end

-- ───────────── tengelyállás (stance): dőlés / nyomtáv / ültetés ─────────────
-- Csak optikai! A teljesítményt (arcade handling zár) nem befolyásolja.
-- Ha a dőlés iránya fordított lenne a szervereden, a két jelet (cam / -cam) cseréld.
local function applyStance(veh, t)
    if not t or not veh or not DoesEntityExist(veh) then return end
    local n = GetVehicleNumberOfWheels(veh)
    if n <= 0 then n = 4 end
    local camF = (t.camberF or 0) * 0.012   -- első kerék dőlés (csúszka -15..15)
    local camR = (t.camberR or 0) * 0.012   -- hátsó kerék dőlés
    local poke = (t.poke or 0) * 0.005       -- nyomtáv kifelé, méterben (0..25 -> 0..0.125 m)
    for i = 0, n - 1 do
        local isFront = (i == 0 or i == 1)
        local cam  = isFront and camF or camR
        local left = (i % 2 == 0)            -- 0,2,4 = bal oldal ; 1,3,5 = jobb oldal
        -- negatív dőlés: a kerék teteje befelé dől (sportos) – oldalanként tükrözve
        SetVehicleWheelYRotation(veh, i, left and cam or -cam)
        -- nyomtáv: a kereket kifelé toljuk (bal: -, jobb: +)
        SetVehicleWheelXOffset(veh, i, left and -poke or poke)
    end
    -- ültetés: a karosszéria magassága a kerekekhez képest (negatív csúszka = lejjebb)
    SetVehicleHandlingFloat(veh, 'CHandlingData', 'fSuspensionRaise', (t.lower or 0) * 0.006)
end

function ApplyCosmetics(veh, t)
    if not t or not veh or not DoesEntityExist(veh) then return end
    SetVehicleModKit(veh, 0)
    if t.paint then
        local pt = t.paint - 1
        local _, col1, pearl = GetVehicleModColor_1(veh)
        local _, col2 = GetVehicleModColor_2(veh)
        SetVehicleModColor_1(veh, pt, col1, pearl)
        SetVehicleModColor_2(veh, pt, col2)
    end
    if t.chameleon then
        -- Kaméleon festés: a gyári szín-index alapján (a custom színeket törölni kell, különben elnyomná)
        ClearVehicleCustomPrimaryColour(veh)
        ClearVehicleCustomSecondaryColour(veh)
        local idx = (Config.ChameleonBaseIndex or 161) + (t.chameleon - 1)
        SetVehicleColours(veh, idx, idx)
    else
        local c1, c2 = COLORS[t.c1 or 0], COLORS[t.c2 or 0]
        if c1 then SetVehicleCustomPrimaryColour(veh, c1[2], c1[3], c1[4]) end
        if c2 then SetVehicleCustomSecondaryColour(veh, c2[2], c2[3], c2[4]) end
    end
    if t.wheelType and WHEEL_TYPES[t.wheelType] then SetVehicleWheelType(veh, WHEEL_TYPES[t.wheelType][1]) end
    if t.wheel then
        SetVehicleMod(veh, 23, t.wheel, t.customTires or false)
    elseif t.customTires then
        SetVehicleMod(veh, 23, GetVehicleMod(veh, 23), true)
    end
    if t.wheelColor and WHEEL_COLORS[t.wheelColor] then
        local pearl = GetVehicleExtraColours(veh)
        SetVehicleExtraColours(veh, pearl, WHEEL_COLORS[t.wheelColor][1])
    end
    for _, m in ipairs(t.mods or {}) do SetVehicleMod(veh, m[1], m[2], false) end
    -- a motor-upgrade törölheti a sebesség-sapkát -> azonnal visszahúzzuk
    if HP_EnforceSpeedCap then HP_EnforceSpeedCap(veh) end
    -- a kerekekhez csak akkor nyúlunk, ha tényleg van tengelyállás beállítva
    -- (így a sima autók kerekeit meg sem érintjük spawnkor)
    if t.camberF or t.camberR or t.poke or t.lower then applyStance(veh, t) end
    if t.tint and TINTS[t.tint] then SetVehicleWindowTint(veh, TINTS[t.tint][1]) end
    if t.neon ~= nil then
        for i = 0, 3 do SetVehicleNeonLightEnabled(veh, i, t.neon) end
    end
    if t.neonColor and COLORS[t.neonColor] then
        local c = COLORS[t.neonColor]
        SetVehicleNeonLightsColour(veh, c[2], c[3], c[4])
    end
    if t.xenon and XENON[t.xenon] then
        local x = XENON[t.xenon][1]
        if x == -2 then
            ToggleVehicleMod(veh, 22, false)
        else
            ToggleVehicleMod(veh, 22, true)
            SetVehicleXenonLightsColor(veh, x)
        end
    end
    if t.plate and PLATES[t.plate] then SetVehicleNumberPlateTextIndex(veh, PLATES[t.plate][1]) end
end

-- ───────────── egyszerű menü (nyilak, Enter, Backspace) ─────────────

local menu = nil
local VISIBLE = 13

function MenuOpen(title, items, onBack)
    menu = { title = title, items = items, sel = 1, top = 1, onBack = onBack }
end

function MenuClose() menu = nil end
function MenuIsOpen() return menu ~= nil end

local function cycle(v, min, max, d)
    v = v + d
    if v < min then v = max elseif v > max then v = min end
    return v
end

CreateThread(function()
    while true do
        if not menu then
            Wait(200)
        else
            Wait(0)
            DisableAllControlActions(0)
            EnableControlAction(0, 1, true)   -- kamera
            EnableControlAction(0, 2, true)
            EnableControlAction(0, 245, true) -- chat

            local m = menu
            local n = #m.items
            if IsDisabledControlJustPressed(0, 172) then m.sel = cycle(m.sel, 1, n, -1) end
            if IsDisabledControlJustPressed(0, 173) then m.sel = cycle(m.sel, 1, n, 1) end
            local it = m.items[m.sel]
            if it then
                if IsDisabledControlJustPressed(0, 174) and it.left then it.left() end
                if IsDisabledControlJustPressed(0, 175) and it.right then it.right() end
                if IsDisabledControlJustPressed(0, 191) and it.select then it.select() end
            end
            if IsDisabledControlJustPressed(0, 194) or IsDisabledControlJustPressed(0, 200) then
                local back = m.onBack
                menu = nil
                if back then back() end
            end

            if menu == m then
                if m.sel < m.top then m.top = m.sel end
                if m.sel > m.top + VISIBLE - 1 then m.top = m.sel - VISIBLE + 1 end
                local x, w, y0, h = 0.165, 0.27, 0.13, 0.034
                DrawRect(x, y0, w, 0.05, 200, 30, 90, 235)
                DrawTxt(x, y0 - 0.019, 0.6, m.title, 255, 255, 255, 255, true, 1)
                local last = math.min(n, m.top + VISIBLE - 1)
                for i = m.top, last do
                    local item = m.items[i]
                    local y = y0 + 0.025 + (i - m.top + 0.5) * h
                    local selected = i == m.sel
                    DrawRect(x, y, w, h, selected and 245 or 15, selected and 245 or 12, selected and 245 or 24, selected and 240 or 210)
                    local r, g, b = selected and 10 or 240, selected and 10 or 240, selected and 10 or 240
                    DrawTxt(x - w / 2 + 0.008, y - 0.013, 0.36, item.label, r, g, b, 255, false, 4)
                    if item.value then
                        local v = item.value()
                        SetTextRightJustify(true)
                        SetTextWrap(0.0, x + w / 2 - 0.008)
                        DrawTxt(x + w / 2 - 0.008, y - 0.013, 0.36, (item.left and '< ' or '') .. v .. (item.right and ' >' or ''), r, g, b, 255, false, 4)
                    end
                end
                local fy = y0 + 0.025 + (last - m.top + 1) * h + 0.018
                DrawRect(x, fy, w, 0.032, 0, 0, 0, 200)
                DrawTxt(x, fy - 0.012, 0.3, 'Fel/Le: választás   Bal/Jobb: módosítás   Enter: OK   Backspace: vissza', 220, 220, 220, 255, true, 4)
                if n > VISIBLE then
                    DrawTxt(x + w / 2 - 0.01, y0 - 0.019, 0.3, ('%d/%d'):format(m.sel, n), 255, 255, 255, 200, false, 4)
                end
            end
        end
    end
end)

-- ───────────── modern tuning-felület (NUI) ─────────────

local cur = nil          -- { veh, key, t, saved, origWheelType }
local cam = nil
local camAngle = 0.0

function HP_TuningOpen() return cur ~= nil end

local function modLabel(veh, modType, v)
    if v < 0 then return 'Gyári' end
    local lbl = GetModTextLabel(veh, modType, v)
    local txt = lbl and GetLabelText(lbl) or 'NULL'
    if not txt or txt == 'NULL' or txt == '' then return ('%d. elem'):format(v + 1) end
    return txt
end

local function modOptions(veh, modType)
    local opts = { { label = 'Gyári', value = -1 } }
    for i = 0, GetNumVehicleMods(veh, modType) - 1 do
        opts[#opts + 1] = { label = modLabel(veh, modType, i), value = i }
    end
    return opts
end

local function listOptions(list, nameOf)
    local opts = { { label = 'Gyári', value = 0 } }
    for i, e in ipairs(list) do opts[#opts + 1] = { label = nameOf(e), value = i } end
    return opts
end

local function colorOptions()
    local opts = { { label = 'Gyári', value = 0, rgb = 'transparent' } }
    for i, c in ipairs(COLORS) do
        opts[#opts + 1] = { label = c[1], value = i, rgb = ('rgb(%d,%d,%d)'):format(c[2], c[3], c[4]) }
    end
    return opts
end

local function chameleonOptions()
    local names = Config.ChameleonNames or {}
    local count = Config.ChameleonCount or #names
    local opts = { { label = 'Nincs', value = 0 } }
    for i = 1, count do
        opts[#opts + 1] = { label = names[i] or ('Kaméleon %d'):format(i), value = i }
    end
    return opts
end

local WHEEL_RGB = { [0] = 'rgb(15,15,15)', [120] = 'rgb(220,220,230)', [111] = 'rgb(245,245,245)', [4] = 'rgb(170,170,175)',
    [27] = 'rgb(190,20,25)', [64] = 'rgb(30,70,200)', [37] = 'rgb(200,160,60)', [92] = 'rgb(140,220,40)' }

local function wheelColorOptions()
    local opts = { { label = 'Gyári', value = 0, rgb = 'transparent' } }
    for i, w in ipairs(WHEEL_COLORS) do opts[#opts + 1] = { label = w[2], value = i, rgb = WHEEL_RGB[w[1]] or 'gray' } end
    return opts
end

local function resetCosmetics(veh)
    SetVehicleModKit(veh, 0)
    for _, bm in ipairs(BODY_MODS) do SetVehicleMod(veh, bm[1], -1, false) end
    SetVehicleWheelType(veh, cur and cur.origWheelType or GetVehicleWheelType(veh))
    SetVehicleMod(veh, 23, -1, false)
    for i = 0, 3 do SetVehicleNeonLightEnabled(veh, i, false) end
    ToggleVehicleMod(veh, 22, false)
    SetVehicleWindowTint(veh, 0)
    ClearVehicleCustomPrimaryColour(veh)
    ClearVehicleCustomSecondaryColour(veh)
    if cur then SetVehicleColours(veh, cur.origCol1 or 0, cur.origCol2 or 0) end
    -- tengelyállás vissza alapra
    SetVehicleHandlingFloat(veh, 'CHandlingData', 'fSuspensionRaise', 0.0)
    local nw = GetVehicleNumberOfWheels(veh); if nw <= 0 then nw = 4 end
    for i = 0, nw - 1 do
        SetVehicleWheelYRotation(veh, i, 0.0)
        SetVehicleWheelXOffset(veh, i, 0.0)
    end
end

local function applyCur()
    local veh, t = cur.veh, cur.t
    if not t.wheelType then SetVehicleWheelType(veh, cur.origWheelType) end
    ApplyCosmetics(veh, t)
end

-- CSAK a megváltoztatott elemet alkalmazza (nem az egész autót) – így pl. egy
-- karosszéria-elem állításakor a kerékhez (felni-mod) hozzá sem nyúlunk, és nem
-- tűnik el pár másodpercre az újratöltés miatt.
local function applyField(veh, t, id, v)
    SetVehicleModKit(veh, 0)
    if id == 'paint' then
        local pt = (t.paint or 1) - 1
        local _, col1, pearl = GetVehicleModColor_1(veh)
        local _, col2 = GetVehicleModColor_2(veh)
        SetVehicleModColor_1(veh, pt, col1, pearl)
        SetVehicleModColor_2(veh, pt, col2)
    elseif id == 'c1' or id == 'c2' then
        if not t.chameleon then
            local c1, c2 = COLORS[t.c1 or 0], COLORS[t.c2 or 0]
            if c1 then SetVehicleCustomPrimaryColour(veh, c1[2], c1[3], c1[4]) else ClearVehicleCustomPrimaryColour(veh) end
            if c2 then SetVehicleCustomSecondaryColour(veh, c2[2], c2[3], c2[4]) else ClearVehicleCustomSecondaryColour(veh) end
        end
    elseif id == 'chameleon' then
        if t.chameleon then
            ClearVehicleCustomPrimaryColour(veh); ClearVehicleCustomSecondaryColour(veh)
            local idx = (Config.ChameleonBaseIndex or 161) + (t.chameleon - 1)
            SetVehicleColours(veh, idx, idx)
        else
            SetVehicleColours(veh, cur.origCol1 or 0, cur.origCol2 or 0)
            local c1, c2 = COLORS[t.c1 or 0], COLORS[t.c2 or 0]
            if c1 then SetVehicleCustomPrimaryColour(veh, c1[2], c1[3], c1[4]) end
            if c2 then SetVehicleCustomSecondaryColour(veh, c2[2], c2[3], c2[4]) end
        end
    elseif id == 'wheelType' then
        if t.wheelType and WHEEL_TYPES[t.wheelType] then SetVehicleWheelType(veh, WHEEL_TYPES[t.wheelType][1])
        else SetVehicleWheelType(veh, cur.origWheelType) end
        SetVehicleMod(veh, 23, t.wheel or -1, t.customTires or false)
    elseif id == 'wheel' then
        SetVehicleMod(veh, 23, t.wheel or -1, t.customTires or false)
    elseif id == 'customTires' then
        SetVehicleMod(veh, 23, GetVehicleMod(veh, 23), t.customTires or false)
    elseif id == 'wheelColor' then
        if t.wheelColor and WHEEL_COLORS[t.wheelColor] then
            local pearl = GetVehicleExtraColours(veh)
            SetVehicleExtraColours(veh, pearl, WHEEL_COLORS[t.wheelColor][1])
        end
    elseif id == 'tint' then
        SetVehicleWindowTint(veh, (t.tint and TINTS[t.tint]) and TINTS[t.tint][1] or 0)
    elseif id == 'neon' then
        for i = 0, 3 do SetVehicleNeonLightEnabled(veh, i, t.neon and true or false) end
    elseif id == 'neonColor' then
        if t.neonColor and COLORS[t.neonColor] then local c = COLORS[t.neonColor]; SetVehicleNeonLightsColour(veh, c[2], c[3], c[4]) end
    elseif id == 'xenon' then
        if t.xenon and XENON[t.xenon] then
            local x = XENON[t.xenon][1]
            if x == -2 then ToggleVehicleMod(veh, 22, false)
            else ToggleVehicleMod(veh, 22, true); SetVehicleXenonLightsColor(veh, x) end
        else ToggleVehicleMod(veh, 22, false) end
    elseif id == 'plate' then
        if t.plate and PLATES[t.plate] then SetVehicleNumberPlateTextIndex(veh, PLATES[t.plate][1]) end
    elseif id == 'camberF' or id == 'camberR' or id == 'poke' or id == 'lower' then
        applyStance(veh, t)
    elseif id:sub(1, 4) == 'mod_' then
        SetVehicleMod(veh, tonumber(id:sub(5)), v, false)
    end
end

local function buildCats()
    local veh, t = cur.veh, cur.t
    local colors = colorOptions()
    local body = {}
    for _, bm in ipairs(BODY_MODS) do
        if GetNumVehicleMods(veh, bm[1]) > 0 then
            body[#body + 1] = { id = 'mod_' .. bm[1], label = bm[2], kind = 'list',
                options = modOptions(veh, bm[1]), value = getMod(t, bm[1]) }
        end
    end
    if #body == 0 then body[1] = { id = 'none', label = 'Ehhez az autóhoz nincs karosszéria-elem.', kind = 'info' } end
    return {
        { id = 'paint', label = 'Fényezés', items = {
            { id = 'paint', label = 'Fényezés típusa', kind = 'chips', options = listOptions(PAINT_TYPES, function(e) return e end), value = t.paint or 0 },
            { id = 'c1', label = 'Fő szín', kind = 'colors', options = colors, value = t.c1 or 0 },
            { id = 'c2', label = 'Másodlagos szín', kind = 'colors', options = colors, value = t.c2 or 0 },
            { id = 'chameleon', label = 'Kaméleon fényezés', kind = 'list', options = chameleonOptions(), value = t.chameleon or 0 },
        } },
        { id = 'wheels', label = 'Felnik', items = {
            { id = 'wheelType', label = 'Felni kategória', kind = 'chips', options = listOptions(WHEEL_TYPES, function(e) return e[2] end), value = t.wheelType or 0 },
            { id = 'wheel', label = 'Felni', kind = 'list', options = modOptions(veh, 23), value = t.wheel or -1 },
            { id = 'customTires', label = 'Egyedi gumi', kind = 'toggle', value = t.customTires and 1 or 0 },
            { id = 'wheelColor', label = 'Felni színe', kind = 'colors', options = wheelColorOptions(), value = t.wheelColor or 0 },
        } },
        { id = 'body', label = 'Karosszéria', items = body },
        { id = 'stance', label = 'Tengelyállás', items = {
            { id = 'camberF', label = 'Első kerék dőlés (camber)', kind = 'range', min = -15, max = 15, step = 1, unit = '°', value = t.camberF or 0 },
            { id = 'camberR', label = 'Hátsó kerék dőlés (camber)', kind = 'range', min = -15, max = 15, step = 1, unit = '°', value = t.camberR or 0 },
            { id = 'poke', label = 'Nyomtáv / szélesítés', kind = 'range', min = 0, max = 25, step = 1, value = t.poke or 0 },
            { id = 'lower', label = 'Ültetés (– lejjebb / + feljebb)', kind = 'range', min = -15, max = 10, step = 1, value = t.lower or 0 },
        } },
        { id = 'lights', label = 'Világítás', items = {
            { id = 'xenon', label = 'Xenon fényszóró', kind = 'chips', options = listOptions(XENON, function(e) return e[2] end), value = t.xenon or 0 },
            { id = 'neon', label = 'Neon', kind = 'toggle', value = t.neon and 1 or 0 },
            { id = 'neonColor', label = 'Neon színe', kind = 'colors', options = colors, value = t.neonColor or 0 },
        } },
        { id = 'other', label = 'Egyéb', items = {
            { id = 'tint', label = 'Ablaksötétítés', kind = 'chips', options = listOptions(TINTS, function(e) return e[2] end), value = t.tint or 0 },
            { id = 'plate', label = 'Rendszám', kind = 'chips', options = listOptions(PLATES, function(e) return e[2] end), value = t.plate or 0 },
        } },
    }
end

local function updateCam()
    if not cam or not cur then return end
    local c = GetEntityCoords(cur.veh)
    local a = math.rad(GetEntityHeading(cur.veh) + 90.0 + camAngle)
    local r = 6.5
    SetCamCoord(cam, c.x + math.cos(a) * r, c.y + math.sin(a) * r, c.z + 1.5)
    PointCamAtCoord(cam, c.x, c.y, c.z + 0.2)
end

local function closeTuning()
    if not cur then return end
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    if cam then
        RenderScriptCams(false, true, 400, true, true)
        DestroyCam(cam, false)
        cam = nil
    end
    FreezeEntityPosition(cur.veh, false)
    cur = nil
end

function OpenTuningMenu(veh)
    if cur then return end
    local key = tostring(GetEntityModel(veh))
    local saved = HPTunes[key]
    local oc1, oc2 = GetVehicleColours(veh)
    cur = { veh = veh, key = key, saved = saved, t = json.decode(json.encode(saved or {})),
            origWheelType = GetVehicleWheelType(veh), origCol1 = oc1, origCol2 = oc2 }
    SetVehicleModKit(veh, 0)
    FreezeEntityPosition(veh, true)
    camAngle = 35.0
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamFov(cam, 50.0)
    updateCam()
    RenderScriptCams(true, true, 500, true, true)
    local name = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(veh)))
    if not name or name == 'NULL' then name = 'Autó' end
    SendNUIMessage({ action = 'open', title = name, cats = buildCats() })
    SetNuiFocus(true, true)
end

RegisterNUICallback('set', function(d, cb)
    if not cur then cb({}) return end
    local t, veh = cur.t, cur.veh
    local id, v = d.id, tonumber(d.value) or 0
    local reply = { ok = true }
    if id == 'paint' then t.paint = v ~= 0 and v or nil
    elseif id == 'c1' then t.c1 = v ~= 0 and v or nil
    elseif id == 'c2' then t.c2 = v ~= 0 and v or nil
    elseif id == 'chameleon' then
        t.chameleon = v ~= 0 and v or nil
        if not t.chameleon then SetVehicleColours(veh, cur.origCol1 or 0, cur.origCol2 or 0) end
    elseif id == 'wheelType' then
        t.wheelType = v ~= 0 and v or nil
        t.wheel = -1
    elseif id == 'wheel' then t.wheel = v
    elseif id == 'customTires' then t.customTires = v == 1 or nil
    elseif id == 'wheelColor' then t.wheelColor = v ~= 0 and v or nil
    elseif id == 'xenon' then t.xenon = v ~= 0 and v or nil
    elseif id == 'neon' then t.neon = v == 1
    elseif id == 'neonColor' then t.neonColor = v ~= 0 and v or nil
    elseif id == 'tint' then t.tint = v ~= 0 and v or nil
    elseif id == 'plate' then t.plate = v ~= 0 and v or nil
    elseif id == 'camberF' then t.camberF = v ~= 0 and v or nil
    elseif id == 'camberR' then t.camberR = v ~= 0 and v or nil
    elseif id == 'poke' then t.poke = v ~= 0 and v or nil
    elseif id == 'lower' then t.lower = v ~= 0 and v or nil
    elseif id:sub(1, 4) == 'mod_' then setMod(t, tonumber(id:sub(5)), v)
    end
    applyField(veh, t, id, v)
    if id == 'wheelType' then reply.wheelOptions = modOptions(veh, 23) end
    cb(reply)
end)

-- csúszkák élő (real-time) alkalmazása húzás közben: csak a tengelyállást frissíti,
-- NEM rajzolja újra a menüt és nem futtatja a teljes ApplyCosmetics-et (gyors, nem villog)
RegisterNUICallback('setLive', function(d, cb)
    if not cur then cb({}) return end
    local t, veh = cur.t, cur.veh
    local id, v = d.id, tonumber(d.value) or 0
    if id == 'camberF' then t.camberF = v ~= 0 and v or nil
    elseif id == 'camberR' then t.camberR = v ~= 0 and v or nil
    elseif id == 'poke' then t.poke = v ~= 0 and v or nil
    elseif id == 'lower' then t.lower = v ~= 0 and v or nil
    else cb({}) return end
    applyStance(veh, t)
    cb({ ok = true })
end)

RegisterNUICallback('rotate', function(d, cb)
    camAngle = camAngle + (tonumber(d.dx) or 0) * 0.35
    updateCam()
    cb({})
end)

RegisterNUICallback('reset', function(_, cb)
    if not cur then cb({}) return end
    cur.t = {}
    resetCosmetics(cur.veh)
    cb({ cats = buildCats() })
end)

RegisterNUICallback('save', function(_, cb)
    if not cur then cb({}) return end
    HPTunes[cur.key] = cur.t
    TriggerServerEvent('hp:tunes:save', cur.key, cur.t)
    Notify('Tuning elmentve! Ezzel az autóval mindig így jelensz meg.')
    closeTuning()
    cb({})
end)

RegisterNUICallback('cancel', function(_, cb)
    if not cur then cb({}) return end
    resetCosmetics(cur.veh)
    if cur.saved then ApplyCosmetics(cur.veh, cur.saved) end
    Notify('Kilépés mentés nélkül.')
    closeTuning()
    cb({})
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and cur then closeTuning() end
end)

-- ───────────── tuning-telepek ─────────────

CreateThread(function()
    for _, s in ipairs(Config.TuningShops) do
        local b = AddBlipForCoord(s.x, s.y, s.z)
        SetBlipSprite(b, 72)
        SetBlipColour(b, 27)
        SetBlipScale(b, 0.8)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(HuFix('Tuning-telep'))
        EndTextCommandSetBlipName(b)
    end
    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and not MenuIsOpen() and not HP_TuningOpen() and not HP_InRound() then
            local p = GetEntityCoords(veh)
            for _, s in ipairs(Config.TuningShops) do
                local d = #(p - vector3(s.x, s.y, s.z))
                if d < 40.0 then
                    sleep = 0
                    if Config.ShowTuningMarker then
                        DrawMarker(1, s.x, s.y, s.z - 1.0, 0, 0, 0, 0, 0, 0, 6.0, 6.0, 0.6, 200, 30, 90, 120, false, false, 2, false, nil, nil, false)
                    end
                    if d < 5.0 then
                        BeginTextCommandDisplayHelp('STRING')
                        AddTextComponentSubstringPlayerName(HuFix('~INPUT_CONTEXT~ Tuning'))
                        EndTextCommandDisplayHelp(0, false, true, -1)
                        if IsControlJustPressed(0, 38) then OpenTuningMenu(veh) end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

-- mentett tuningok betöltése
RegisterNetEvent('hp:tunes:all', function(all)
    HPTunes = all or {}
end)

AddEventHandler('onClientResourceStart', function(res)
    if res == GetCurrentResourceName() then TriggerServerEvent('hp:tunes:get') end
end)

-- A kerék-dőlést (camber) és nyomtávot (poke) MINDEN KÉPKOCKÁN visszatesszük,
-- mert ezek a natívok maguktól lenullázódnak, és ha nem frissülnek, a kerekek
-- "eltűnnek". Csak akkor pörög gyorsan, ha tényleg van dőlés/nyomtáv beállítva.
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            local t
            if cur and cur.veh == veh then t = cur.t
            else t = HPTunes[tostring(GetEntityModel(veh))] end
            if t and (t.camberF or t.camberR or t.poke) then
                local n = GetVehicleNumberOfWheels(veh); if n <= 0 then n = 4 end
                local camF = (t.camberF or 0) * 0.012
                local camR = (t.camberR or 0) * 0.012
                local poke = (t.poke or 0) * 0.005
                for i = 0, n - 1 do
                    local cam  = (i == 0 or i == 1) and camF or camR
                    local left = (i % 2 == 0)
                    SetVehicleWheelYRotation(veh, i, left and cam or -cam)
                    SetVehicleWheelXOffset(veh, i, left and -poke or poke)
                end
                sleep = 0
            end
        end
        Wait(sleep)
    end
end)
