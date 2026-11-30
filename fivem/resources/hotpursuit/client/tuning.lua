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
local WHEEL_TYPES = { { 0, 'Sport' }, { 1, 'Muscle' }, { 2, 'Lowrider' }, { 3, 'SUV' }, { 4, 'Terep' }, { 5, 'Tuner' }, { 7, 'Prémium' } }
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
    local c1, c2 = COLORS[t.c1 or 0], COLORS[t.c2 or 0]
    if c1 then SetVehicleCustomPrimaryColour(veh, c1[2], c1[3], c1[4]) end
    if c2 then SetVehicleCustomSecondaryColour(veh, c2[2], c2[3], c2[4]) end
    if t.wheelType and WHEEL_TYPES[t.wheelType] then SetVehicleWheelType(veh, WHEEL_TYPES[t.wheelType][1]) end
    if t.wheel then SetVehicleMod(veh, 23, t.wheel, false) end
    if t.wheelColor and WHEEL_COLORS[t.wheelColor] then
        local pearl = GetVehicleExtraColours(veh)
        SetVehicleExtraColours(veh, pearl, WHEEL_COLORS[t.wheelColor][1])
    end
    for _, m in ipairs(t.mods or {}) do SetVehicleMod(veh, m[1], m[2], false) end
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

-- ───────────── tuning menü ─────────────

local function listItem(label, list, getIdx, setIdx, nameOf, allowNil)
    local min = allowNil and 0 or 1
    return {
        label = label,
        value = function()
            local i = getIdx()
            if not i or i == 0 then return 'Gyári' end
            return nameOf(list[i])
        end,
        left = function() setIdx(cycle(getIdx() or 0, min, #list, -1)) end,
        right = function() setIdx(cycle(getIdx() or 0, min, #list, 1)) end,
    }
end

local function modLabel(veh, modType, v)
    if v < 0 then return 'Gyári' end
    local lbl = GetModTextLabel(veh, modType, v)
    local txt = lbl and GetLabelText(lbl) or 'NULL'
    if not txt or txt == 'NULL' or txt == '' then return ('%d. elem'):format(v + 1) end
    return txt
end

function OpenTuningMenu(veh, onSaved)
    local key = tostring(GetEntityModel(veh))
    local saved = HPTunes[key]
    local t = json.decode(json.encode(saved or {}))
    local function apply() ApplyCosmetics(veh, t) end
    SetVehicleModKit(veh, 0)
    FreezeEntityPosition(veh, true)

    local items = {}
    local function name1(e) return e end
    items[#items + 1] = listItem('Fényezés típusa', PAINT_TYPES, function() return t.paint end,
        function(i) t.paint = i ~= 0 and i or nil apply() end, name1, true)
    items[#items + 1] = listItem('Fő szín', COLORS, function() return t.c1 end,
        function(i) t.c1 = i ~= 0 and i or nil apply() end, function(e) return e[1] end, true)
    items[#items + 1] = listItem('Másodlagos szín', COLORS, function() return t.c2 end,
        function(i) t.c2 = i ~= 0 and i or nil apply() end, function(e) return e[1] end, true)
    items[#items + 1] = listItem('Felni típusa', WHEEL_TYPES, function() return t.wheelType end,
        function(i) t.wheelType = i ~= 0 and i or nil t.wheel = -1 apply() end, function(e) return e[2] end, true)
    items[#items + 1] = {
        label = 'Felni',
        value = function() return modLabel(veh, 23, t.wheel or -1) end,
        left = function() t.wheel = cycle(t.wheel or -1, -1, GetNumVehicleMods(veh, 23) - 1, -1) apply() end,
        right = function() t.wheel = cycle(t.wheel or -1, -1, GetNumVehicleMods(veh, 23) - 1, 1) apply() end,
    }
    items[#items + 1] = listItem('Felni színe', WHEEL_COLORS, function() return t.wheelColor end,
        function(i) t.wheelColor = i ~= 0 and i or nil apply() end, function(e) return e[2] end, true)
    for _, bm in ipairs(BODY_MODS) do
        local modType, label = bm[1], bm[2]
        local count = GetNumVehicleMods(veh, modType)
        if count > 0 then
            items[#items + 1] = {
                label = label,
                value = function() return modLabel(veh, modType, getMod(t, modType)) end,
                left = function() setMod(t, modType, cycle(getMod(t, modType), -1, count - 1, -1)) apply() end,
                right = function() setMod(t, modType, cycle(getMod(t, modType), -1, count - 1, 1)) apply() end,
            }
        end
    end
    items[#items + 1] = listItem('Ablaksötétítés', TINTS, function() return t.tint end,
        function(i) t.tint = i ~= 0 and i or nil apply() end, function(e) return e[2] end, true)
    items[#items + 1] = {
        label = 'Neon',
        value = function() return t.neon and 'Be' or 'Ki' end,
        left = function() t.neon = not t.neon apply() end,
        right = function() t.neon = not t.neon apply() end,
    }
    items[#items + 1] = listItem('Neon színe', COLORS, function() return t.neonColor end,
        function(i) t.neonColor = i ~= 0 and i or nil apply() end, function(e) return e[1] end, true)
    items[#items + 1] = listItem('Xenon fényszóró', XENON, function() return t.xenon end,
        function(i) t.xenon = i ~= 0 and i or nil apply() end, function(e) return e[2] end, true)
    items[#items + 1] = listItem('Rendszám', PLATES, function() return t.plate end,
        function(i) t.plate = i ~= 0 and i or nil apply() end, function(e) return e[2] end, true)

    local function finish()
        FreezeEntityPosition(veh, false)
    end
    items[#items + 1] = {
        label = '>> MENTÉS ÉS KILÉPÉS',
        select = function()
            HPTunes[key] = t
            TriggerServerEvent('hp:tunes:save', key, t)
            Notify('Tuning elmentve! Ezzel az autóval mindig így jelensz meg.')
            MenuClose()
            finish()
            if onSaved then onSaved() end
        end,
    }
    items[#items + 1] = {
        label = '>> Minden gyárira',
        select = function()
            t = {}
            SetVehicleModKit(veh, 0)
            for _, bm in ipairs(BODY_MODS) do SetVehicleMod(veh, bm[1], -1, false) end
            SetVehicleMod(veh, 23, -1, false)
            for i = 0, 3 do SetVehicleNeonLightEnabled(veh, i, false) end
            ToggleVehicleMod(veh, 22, false)
            SetVehicleWindowTint(veh, 0)
            ClearVehicleCustomPrimaryColour(veh)
            ClearVehicleCustomSecondaryColour(veh)
            Notify('Visszaállítva gyárira (mentéshez: MENTÉS ÉS KILÉPÉS).')
        end,
    }

    MenuOpen('TUNING', items, function()
        -- kilépés mentés nélkül: vissza a mentett állapotra
        if saved then ApplyCosmetics(veh, saved) end
        finish()
        Notify('Kilépés mentés nélkül.')
    end)
end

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
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped and not MenuIsOpen() and not HP_InRound() then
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
