-- ╔══════════════════════════════════════════════════════════════╗
-- ║  RUHABOLT – öltözködés + gardrób (szettek mentése)            ║
-- ║  - boltok a térképen (blip + marker, E: belépés)              ║
-- ║  - csak ruhák (arc/frizura NEM)                               ║
-- ║  - több nevezett szett menthető és bármikor visszavehető      ║
-- ║  A szettek a játékos gépén mentődnek (KVP).                   ║
-- ╚══════════════════════════════════════════════════════════════╝

local OUTFIT_KVP = 'hp_outfits'

-- Boltok helyei (klasszikus GTA ruhabolt-koordináták)
local SHOPS = {
    vector3(72.3, -1399.1, 29.4),    vector3(-703.8, -152.3, 37.4),
    vector3(-167.9, -299.0, 39.7),   vector3(428.7, -800.1, 29.5),
    vector3(-829.4, -1073.7, 11.3),  vector3(-1447.8, -242.5, 49.8),
    vector3(11.6, 6514.2, 31.8),     vector3(123.6, -219.4, 54.6),
    vector3(1696.5, 4829.3, 42.1),   vector3(618.1, 2759.6, 42.1),
    vector3(-1193.4, -772.3, 17.3),  vector3(-3172.5, 1048.1, 20.9),
    vector3(1190.5, 2713.4, 38.2),
}

-- Ruha-komponensek (SetPedComponentVariation):  { id, címke }
local COMPONENTS = {
    { 11, 'Felső' }, { 8, 'Trikó / alsó felső' }, { 3, 'Felsőtest / kar' },
    { 4, 'Nadrág' }, { 6, 'Cipő' }, { 9, 'Mellény / páncél' },
    { 5, 'Táska' }, { 7, 'Nyaklánc / kiegészítő' }, { 1, 'Maszk' }, { 10, 'Felirat / matrica' },
}
-- Kiegészítők (SetPedPropIndex):  { id, címke }   (-1 = nincs)
local PROPS = {
    { 0, 'Sapka / kalap' }, { 1, 'Szemüveg' }, { 2, 'Fülbevaló' }, { 6, 'Óra' }, { 7, 'Karkötő' },
}

local function k(n) return tostring(n) end

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, true)
end

-- ───────────── gardrób (KVP) ─────────────

local function loadOutfits()
    local raw = GetResourceKvpString(OUTFIT_KVP)
    if not raw or raw == '' then return {} end
    local ok, d = pcall(json.decode, raw)
    return (ok and type(d) == 'table') and d or {}
end

local function saveOutfits(tbl)
    SetResourceKvp(OUTFIT_KVP, json.encode(tbl))
end

local function outfitList()
    local items = {}
    for name, o in pairs(loadOutfits()) do
        items[#items + 1] = { name = name, model = o.model or '' }
    end
    table.sort(items, function(a, b) return a.name < b.name end)
    return items
end

-- ───────────── aktuális öltözet kiolvasása / felvétele ─────────────

local function getCurrent()
    local ped = PlayerPedId()
    local o = { model = (GetEntityModel(ped) == GetHashKey('mp_f_freemode_01')) and 'mp_f_freemode_01' or 'mp_m_freemode_01',
                comps = {}, props = {} }
    for _, c in ipairs(COMPONENTS) do
        o.comps[k(c[1])] = { GetPedDrawableVariation(ped, c[1]), GetPedTextureVariation(ped, c[1]) }
    end
    for _, p in ipairs(PROPS) do
        o.props[k(p[1])] = { GetPedPropIndex(ped, p[1]), GetPedPropTextureIndex(ped, p[1]) }
    end
    return o
end

local function applyOutfit(o)
    if not o then return end
    local ped = PlayerPedId()
    for id, v in pairs(o.comps or {}) do
        SetPedComponentVariation(ped, tonumber(id), v[1] or 0, v[2] or 0, 0)
    end
    for id, v in pairs(o.props or {}) do
        if (v[1] or -1) < 0 then ClearPedProp(ped, tonumber(id))
        else SetPedPropIndex(ped, tonumber(id), v[1], v[2] or 0, true) end
    end
end

-- az éppen szerkesztett öltözet
local cur = nil   -- { o = {...} }
local cam, camMode, zoom = nil, 'body', 1.0

local function limits()
    local ped = PlayerPedId()
    local L = { comps = {}, props = {} }
    for _, c in ipairs(COMPONENTS) do
        local d = cur.o.comps[k(c[1])] and cur.o.comps[k(c[1])][1] or 0
        L.comps[k(c[1])] = {
            max = GetNumberOfPedDrawableVariations(ped, c[1]),
            tex = GetNumberOfPedTextureVariations(ped, c[1], d),
        }
    end
    for _, p in ipairs(PROPS) do
        local d = cur.o.props[k(p[1])] and cur.o.props[k(p[1])][1] or -1
        L.props[k(p[1])] = {
            max = GetNumberOfPedPropDrawableVariations(ped, p[1]),
            tex = d >= 0 and GetNumberOfPedPropTextureVariations(ped, p[1], d) or 1,
        }
    end
    return L
end

local function catList()
    local cats = {}
    for _, c in ipairs(COMPONENTS) do cats[#cats + 1] = { id = 'c' .. c[1], label = c[2], kind = 'comp', cid = c[1] } end
    for _, p in ipairs(PROPS) do cats[#cats + 1] = { id = 'p' .. p[1], label = p[2], kind = 'prop', cid = p[1] } end
    return cats
end

-- ───────────── kamera ─────────────

local CAMS = {
    body = { off = vector3(0.0, 1.9, 0.3),  look = vector3(0.0, 0.0, 0.15), fov = 48.0 },
    full = { off = vector3(0.0, 3.0, 0.0),  look = vector3(0.0, 0.0, -0.2), fov = 48.0 },
    legs = { off = vector3(0.0, 1.4, -0.6), look = vector3(0.0, 0.0, -0.7), fov = 42.0 },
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

-- ───────────── nyitás / zárás ─────────────

local function closeStore(restore)
    if not cur then return end
    local backup = cur.backup
    cur = nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'rb:close' })
    if restore and backup then applyOutfit(backup) end
    if cam then
        RenderScriptCams(false, true, 400, true, true)
        DestroyCam(cam, false)
        cam = nil
    end
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, false)
    ClearPedTasks(ped)
end

local function openStore()
    if cur then return end
    local o = getCurrent()
    cur = { o = o, backup = getCurrent() }   -- backup = Mégse esetén visszaáll
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)
    ClearPedTasksImmediately(ped)
    camMode, zoom = 'body', 1.0
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    updateCam()
    RenderScriptCams(true, true, 500, true, true)
    SendNUIMessage({
        action = 'rb:open',
        cats = catList(),
        comps = o.comps, props = o.props,
        limits = limits(),
        outfits = outfitList(),
    })
    SetNuiFocus(true, true)
end

-- ───────────── NUI visszahívások ─────────────

RegisterNUICallback('rb:change', function(d, cb)
    if not cur then cb({}) return end
    local kind, id, field, v = d.kind, tostring(d.id), d.field, tonumber(d.value) or 0
    local tbl = kind == 'comp' and cur.o.comps or cur.o.props
    tbl[id] = tbl[id] or { kind == 'prop' and -1 or 0, 0 }
    if field == 'd' then
        tbl[id] = { math.floor(v), 0 }   -- új ruhadarab -> textúra vissza 0-ra
    else
        tbl[id][2] = math.floor(v)
    end
    applyOutfit(cur.o)
    cb({ limits = limits() })
end)

RegisterNUICallback('rb:cam', function(d, cb)
    camMode = d.mode or 'body'; zoom = 1.0; updateCam(); cb({})
end)

RegisterNUICallback('rb:zoom', function(d, cb)
    zoom = math.max(0.4, math.min(1.8, zoom + (tonumber(d.delta) or 0) * 0.08)); updateCam(); cb({})
end)

RegisterNUICallback('rb:rotate', function(d, cb)
    local ped = PlayerPedId()
    SetEntityHeading(ped, GetEntityHeading(ped) + (tonumber(d.dx) or 0) * 0.5)
    updateCam(); cb({})
end)

RegisterNUICallback('rb:save', function(d, cb)
    if not cur then cb({}) return end
    local name = (d.name or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if name == '' then notify('~r~Adj nevet a szettnek!') cb({}) return end
    local all = loadOutfits()
    all[name] = { model = cur.o.model, comps = cur.o.comps, props = cur.o.props }
    saveOutfits(all)
    notify('~g~Szett elmentve: ~w~' .. name)
    cb({ outfits = outfitList() })
end)

RegisterNUICallback('rb:wear', function(d, cb)
    if not cur then cb({}) return end
    local all = loadOutfits()
    local o = all[d.name or '']
    if not o then cb({}) return end
    if o.model and o.model ~= cur.o.model then
        notify('~y~Figyelem: ez a szett másik karaktermodellhez készült, lehet hogy furán néz ki.')
    end
    cur.o = { model = cur.o.model, comps = o.comps or {}, props = o.props or {} }
    applyOutfit(cur.o)
    cb({ comps = cur.o.comps, props = cur.o.props, limits = limits() })
end)

RegisterNUICallback('rb:delete', function(d, cb)
    local all = loadOutfits()
    all[d.name or ''] = nil
    saveOutfits(all)
    notify('~y~Szett törölve: ~w~' .. (d.name or ''))
    cb({ outfits = outfitList() })
end)

RegisterNUICallback('rb:close', function(d, cb)
    closeStore(d and d.cancel)   -- cancel=true -> visszaáll az eredeti ruha
    cb({})
end)

-- ───────────── /ruhatar parancs: gardrób bárhol (öltözés nélkül nyit) ─────────────
-- (ugyanaz a menü, csak nem bolt kell hozzá)
RegisterCommand('ruhatar', function()
    if cur then return end
    openStore()
end, false)

TriggerEvent('chat:addSuggestion', '/ruhatar', 'Gardrób / öltözködés bárhol')

-- ───────────── boltok: blip + marker + belépés ─────────────

CreateThread(function()
    for _, s in ipairs(SHOPS) do
        local b = AddBlipForCoord(s.x, s.y, s.z)
        SetBlipSprite(b, 73)          -- póló ikon
        SetBlipColour(b, 0)
        SetBlipScale(b, 0.85)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName('Ruhabolt')
        EndTextCommandSetBlipName(b)
    end
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        if not cur and not IsPedInAnyVehicle(ped, false) then
            local p = GetEntityCoords(ped)
            for _, s in ipairs(SHOPS) do
                local d = #(p - s)
                if d < 20.0 then
                    sleep = 0
                    DrawMarker(1, s.x, s.y, s.z - 1.0, 0, 0, 0, 0, 0, 0, 1.4, 1.4, 0.5, 255, 46, 126, 120, false, false, 2, false, nil, nil, false)
                    if d < 1.6 then
                        BeginTextCommandDisplayHelp('STRING')
                        AddTextComponentSubstringPlayerName('~INPUT_CONTEXT~ Ruhabolt – öltözködés')
                        EndTextCommandDisplayHelp(0, false, true, -1)
                        if IsControlJustPressed(0, 38) then openStore() end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and cur then closeStore(false) end
end)
