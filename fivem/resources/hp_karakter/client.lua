-- Modern karakterkészítő: a kinézet a játékos gépén mentődik (KVP), és bármikor ráhúzható.

local KVP = 'hp_look'
local look, saved = nil, nil
local isOpen = false
local cam = nil
local camMode = 'body'
local zoom = 1.0
local onDone = nil
local firstJoin = false

local MALE, FEMALE = 'mp_m_freemode_01', 'mp_f_freemode_01'

local COMPONENTS = { 11, 8, 3, 4, 6, 7, 9, 5, 1 }
local PROPS = { 0, 1, 2, 6, 7 }
local OVERLAYS = {   -- id, színtípus (1 = hajszín, 2 = sminkszín, 0 = nincs)
    { 1, 1 }, { 2, 1 }, { 10, 1 }, { 4, 0 }, { 5, 2 }, { 8, 2 }, { 3, 0 }, { 6, 0 }, { 0, 0 }, { 9, 0 },
}

local function k(n) return tostring(n) end

local function defaultLook(model)
    local l = {
        model = model,
        head = { mother = 21, father = 0, shape = 0.5, skin = 0.5 },
        features = {}, hair = { style = 0, color = 0, highlight = 0 }, eye = 0,
        overlays = {}, comps = {}, props = {},
    }
    for i = 1, 20 do l.features[i] = 0.0 end
    for _, o in ipairs(OVERLAYS) do l.overlays[k(o[1])] = { idx = -1, op = 1.0, color = 0 } end
    l.overlays['2'] = { idx = 0, op = 1.0, color = 0 }   -- szemöldök
    for _, id in ipairs(COMPONENTS) do l.comps[k(id)] = { 0, 0 } end
    l.comps['1'] = { 0, 0 }
    l.comps['5'] = { 0, 0 }
    l.comps['9'] = { 0, 0 }
    if model == MALE then
        l.comps['11'] = { 0, 0 }; l.comps['8'] = { 15, 0 }; l.comps['3'] = { 0, 0 }
        l.comps['4'] = { 0, 0 }; l.comps['6'] = { 1, 0 }; l.comps['7'] = { 0, 0 }
    else
        l.comps['11'] = { 0, 0 }; l.comps['8'] = { 14, 0 }; l.comps['3'] = { 0, 0 }
        l.comps['4'] = { 0, 0 }; l.comps['6'] = { 0, 0 }; l.comps['7'] = { 0, 0 }
        l.head.mother, l.head.father, l.head.shape = 21, 0, 0.1
    end
    for _, id in ipairs(PROPS) do l.props[k(id)] = { -1, 0 } end
    return l
end

-- ───────────── presetek (kiinduló kinézetek) ─────────────
-- Mindegyik az adott nemhez tartozó defaultLook-ra épül rá (csak az eltéréseket adjuk meg).
local PRESETS = {
    { id = 'm_street', label = 'Utcai srác', cat = 'Férfi', model = MALE,
      head = { mother = 4, father = 2, shape = 0.45, skin = 0.5 }, hair = { style = 6, color = 1, highlight = 0 }, eye = 4,
      overlays = { ['1'] = { idx = 1, op = 0.6, color = 1 }, ['2'] = { idx = 5, op = 0.9, color = 1 } },
      comps = { ['11'] = { 5, 0 }, ['8'] = { 15, 0 }, ['4'] = { 4, 0 }, ['6'] = { 1, 0 } } },
    { id = 'm_sport', label = 'Sportos srác', cat = 'Férfi', model = MALE,
      head = { mother = 0, father = 10, shape = 0.5, skin = 0.4 }, hair = { style = 3, color = 0, highlight = 0 }, eye = 1,
      overlays = { ['2'] = { idx = 3, op = 1.0, color = 0 } },
      comps = { ['11'] = { 1, 0 }, ['8'] = { 15, 0 }, ['4'] = { 1, 0 }, ['6'] = { 1, 0 } } },
    { id = 'm_suit', label = 'Öltönyös', cat = 'Férfi', model = MALE,
      head = { mother = 8, father = 4, shape = 0.5, skin = 0.6 }, hair = { style = 2, color = 2, highlight = 0 }, eye = 3,
      overlays = { ['2'] = { idx = 2, op = 1.0, color = 2 } },
      comps = { ['11'] = { 4, 0 }, ['8'] = { 0, 0 }, ['4'] = { 0, 0 }, ['6'] = { 0, 0 } } },
    { id = 'f_sport', label = 'Sport lány', cat = 'Nő', model = FEMALE,
      head = { mother = 21, father = 0, shape = 0.1, skin = 0.5 }, hair = { style = 5, color = 4, highlight = 0 }, eye = 2,
      overlays = { ['2'] = { idx = 4, op = 0.9, color = 4 } },
      comps = { ['11'] = { 2, 0 }, ['8'] = { 2, 0 }, ['4'] = { 2, 0 }, ['6'] = { 2, 0 } } },
    { id = 'f_business', label = 'Üzletasszony', cat = 'Nő', model = FEMALE,
      head = { mother = 15, father = 3, shape = 0.2, skin = 0.55 }, hair = { style = 3, color = 1, highlight = 0 }, eye = 4,
      overlays = { ['2'] = { idx = 3, op = 1.0, color = 1 }, ['8'] = { idx = 2, op = 0.6, color = 2 } },
      comps = { ['11'] = { 5, 0 }, ['8'] = { 5, 0 }, ['4'] = { 5, 0 }, ['6'] = { 5, 0 } } },
    { id = 'f_street', label = 'Utcai lány', cat = 'Nő', model = FEMALE,
      head = { mother = 25, father = 8, shape = 0.3, skin = 0.45 }, hair = { style = 8, color = 3, highlight = 0 }, eye = 5,
      overlays = { ['2'] = { idx = 6, op = 0.9, color = 3 } },
      comps = { ['11'] = { 3, 0 }, ['8'] = { 3, 0 }, ['4'] = { 3, 0 }, ['6'] = { 1, 0 } } },
}

local function buildPreset(p)
    local l = defaultLook(p.model)
    if p.head then for kk, vv in pairs(p.head) do l.head[kk] = vv end end
    if p.hair then for kk, vv in pairs(p.hair) do l.hair[kk] = vv end end
    if p.eye ~= nil then l.eye = p.eye end
    if p.overlays then for id, vv in pairs(p.overlays) do l.overlays[id] = vv end end
    if p.comps then for id, vv in pairs(p.comps) do l.comps[id] = vv end end
    if p.props then for id, vv in pairs(p.props) do l.props[id] = vv end end
    return l
end

local function presetItems()
    local items = {}
    if saved then
        items[#items + 1] = { id = '__saved__', label = '⭐ Mentett karakterem', desc = 'A korábban elmentett kinézeted' }
    end
    items[#items + 1] = { id = '__blank_m__', label = 'Üres – Férfi', desc = 'Alap freemode férfi, nulláról' }
    items[#items + 1] = { id = '__blank_f__', label = 'Üres – Nő', desc = 'Alap freemode nő, nulláról' }
    for _, p in ipairs(PRESETS) do
        items[#items + 1] = { id = p.id, label = p.label, desc = p.cat }
    end
    return items
end

local function loadSaved()
    local raw = GetResourceKvpString(KVP)
    if not raw or raw == '' then return nil end
    local ok, d = pcall(json.decode, raw)
    if ok and type(d) == 'table' and d.model then return d end
    return nil
end

local function setModel(model)
    local hash = GetHashKey(model)
    if GetEntityModel(PlayerPedId()) == hash then return end
    RequestModel(hash)
    local t = GetGameTimer()
    while not HasModelLoaded(hash) and GetGameTimer() - t < 10000 do Wait(0) end
    SetPlayerModel(PlayerId(), hash)
    SetModelAsNoLongerNeeded(hash)
    SetPedDefaultComponentVariation(PlayerPedId())
end

local function apply(l)
    if not l then return end
    setModel(l.model)
    local ped = PlayerPedId()
    local h = l.head
    SetPedHeadBlendData(ped, h.mother, h.father, 0, h.mother, h.father, 0, h.shape + 0.0, h.skin + 0.0, 0.0, false)
    for i = 1, 20 do SetPedFaceFeature(ped, i - 1, (l.features[i] or 0.0) + 0.0) end
    SetPedComponentVariation(ped, 2, l.hair.style, 0, 0)
    SetPedHairColor(ped, l.hair.color, l.hair.highlight)
    SetPedEyeColor(ped, l.eye)
    for _, o in ipairs(OVERLAYS) do
        local v = l.overlays[k(o[1])]
        if v then
            SetPedHeadOverlay(ped, o[1], v.idx < 0 and 255 or v.idx, (v.op or 1.0) + 0.0)
            if o[2] > 0 then SetPedHeadOverlayColor(ped, o[1], o[2], v.color or 0, v.color or 0) end
        end
    end
    for id, v in pairs(l.comps) do SetPedComponentVariation(ped, tonumber(id), v[1], v[2], 0) end
    for id, v in pairs(l.props) do
        if v[1] < 0 then ClearPedProp(ped, tonumber(id)) else SetPedPropIndex(ped, tonumber(id), v[1], v[2], true) end
    end
end

local function limits()
    local ped = PlayerPedId()
    local L = { comps = {}, props = {}, overlays = {}, hairStyles = GetNumberOfPedDrawableVariations(ped, 2),
                hairColors = {}, makeupColors = {} }
    for _, id in ipairs(COMPONENTS) do
        local d = look.comps[k(id)] and look.comps[k(id)][1] or 0
        L.comps[k(id)] = { max = GetNumberOfPedDrawableVariations(ped, id), tex = GetNumberOfPedTextureVariations(ped, id, d) }
    end
    for _, id in ipairs(PROPS) do
        local d = look.props[k(id)] and look.props[k(id)][1] or -1
        L.props[k(id)] = { max = GetNumberOfPedPropDrawableVariations(ped, id),
                           tex = d >= 0 and GetNumberOfPedPropTextureVariations(ped, id, d) or 1 }
    end
    for _, o in ipairs(OVERLAYS) do L.overlays[k(o[1])] = GetPedHeadOverlayNum(o[1]) end
    for i = 0, GetNumHairColors() - 1 do
        local r, g, b = GetPedHairRgbColor(i)
        L.hairColors[#L.hairColors + 1] = ('rgb(%d,%d,%d)'):format(r, g, b)
    end
    for i = 0, GetNumMakeupColors() - 1 do
        local r, g, b = GetPedMakeupRgbColor(i)
        L.makeupColors[#L.makeupColors + 1] = ('rgb(%d,%d,%d)'):format(r, g, b)
    end
    return L
end

-- ───────────── kamera ─────────────

local CAMS = {
    face = { off = vector3(0.0, 0.75, 0.65), look = vector3(0.0, 0.0, 0.62), fov = 35.0 },
    body = { off = vector3(0.0, 1.6, 0.35), look = vector3(0.0, 0.0, 0.2), fov = 45.0 },
    full = { off = vector3(0.0, 2.8, 0.1), look = vector3(0.0, 0.0, -0.15), fov = 45.0 },
}

local function updateCam()
    if not cam then return end
    local ped = PlayerPedId()
    local c = CAMS[camMode] or CAMS.body
    local p = GetOffsetFromEntityInWorldCoords(ped, c.off.x, c.off.y * zoom, c.off.z)
    local t = GetOffsetFromEntityInWorldCoords(ped, c.look.x, c.look.y, c.look.z)
    SetCamCoord(cam, p.x, p.y, p.z)
    PointCamAtCoord(cam, t.x, t.y, t.z)
    SetCamFov(cam, c.fov)
end

local function close(save)
    if not isOpen then return end
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    if save then
        saved = look
        SetResourceKvp(KVP, json.encode(look))
    else
        if saved then apply(saved) end
    end
    if cam then
        RenderScriptCams(false, true, 400, true, true)
        DestroyCam(cam, false)
        cam = nil
    end
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, false)
    ClearPedTasks(ped)
    local cb = onDone
    onDone = nil
    if cb then cb(save) end
end

local function open(cb)
    if isOpen then return end
    isOpen = true
    onDone = cb
    saved = loadSaved()
    firstJoin = saved == nil
    look = json.decode(json.encode(saved or defaultLook(MALE)))
    apply(look)
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)
    ClearPedTasksImmediately(ped)
    camMode = 'body'
    zoom = 1.0
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    updateCam()
    RenderScriptCams(true, true, 500, true, true)
    -- Először a preset-választó (grid) jelenik meg; a részletes szerkesztő a választás után nyílik.
    SendNUIMessage({ action = 'presets', items = presetItems(), first = firstJoin })
    SetNuiFocus(true, true)
end

-- Preset kiválasztása a kezdő grid-ből -> beállítja a look-ot és megnyitja a szerkesztőt
RegisterNUICallback('preset', function(d, cb)
    if not isOpen then cb({}) return end
    local id = d and d.id
    if id == '__saved__' and saved then
        look = json.decode(json.encode(saved))
    elseif id == '__blank_f__' then
        look = defaultLook(FEMALE)
    elseif id == '__blank_m__' then
        look = defaultLook(MALE)
    else
        for _, p in ipairs(PRESETS) do
            if p.id == id then look = buildPreset(p) break end
        end
    end
    if not look then look = defaultLook(MALE) end
    apply(look)
    camMode = 'body'
    zoom = 1.0
    updateCam()
    SendNUIMessage({ action = 'open', look = look, limits = limits(), first = firstJoin })
    cb({})
end)

-- ───────────── NUI ─────────────

RegisterNUICallback('set', function(d, cb)
    if not isOpen then cb({}) return end
    local what, id, field, v = d.what, tostring(d.id or ''), d.field, tonumber(d.value) or 0
    local reply = {}
    if what == 'model' then
        local m = v == 1 and FEMALE or MALE
        if m ~= look.model then
            look = defaultLook(m)
            apply(look)
            reply.look = look
            reply.limits = limits()
            updateCam()
        end
    elseif what == 'head' then look.head[field] = v
    elseif what == 'feature' then look.features[tonumber(id)] = v
    elseif what == 'hair' then look.hair[field] = math.floor(v)
    elseif what == 'eye' then look.eye = math.floor(v)
    elseif what == 'overlay' then
        look.overlays[id] = look.overlays[id] or { idx = -1, op = 1.0, color = 0 }
        look.overlays[id][field] = field == 'op' and v or math.floor(v)
    elseif what == 'comp' or what == 'prop' then
        local tbl = what == 'comp' and look.comps or look.props
        tbl[id] = tbl[id] or { 0, 0 }
        if field == 'd' then
            tbl[id] = { math.floor(v), 0 }
        else
            tbl[id][2] = math.floor(v)
        end
    end
    apply(look)
    if what == 'comp' or what == 'prop' then reply.limits = limits() end
    cb(reply)
end)

RegisterNUICallback('zoom', function(d, cb)
    zoom = math.max(0.35, math.min(1.8, zoom + (tonumber(d.delta) or 0) * 0.08))
    updateCam()
    cb({})
end)

RegisterNUICallback('cam', function(d, cb)
    camMode = d.mode or 'body'
    zoom = 1.0
    updateCam()
    cb({})
end)

RegisterNUICallback('rotate', function(d, cb)
    local ped = PlayerPedId()
    SetEntityHeading(ped, GetEntityHeading(ped) + (tonumber(d.dx) or 0) * 0.5)
    updateCam()
    cb({})
end)

RegisterNUICallback('save', function(_, cb) close(true) cb({}) end)
RegisterNUICallback('cancel', function(_, cb) close(false) cb({}) end)

-- ───────────── exportok a többi scriptnek ─────────────

exports('open', function(cb) open(cb) end)
exports('isOpen', function() return isOpen end)
exports('hasLook', function() return loadSaved() ~= nil end)
exports('getModel', function()
    local l = loadSaved()
    return l and l.model or nil
end)
exports('applySaved', function()
    local l = loadSaved()
    if not l then return false end
    apply(l)
    return true
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and isOpen then close(false) end
end)
