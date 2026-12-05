-- Autó- és ped-választó menü (grafikus NUI picker)
--   F5 / /autok   -> autóválasztó (Config.RacerCars + Config.CopCars)
--   F7 / /pedek   -> ped-választó  (Config.PedMenu)
-- A kiválasztást a meglévő /car és /ped parancsokra bízzuk (azok kezelik a
-- spawnt, a tuning visszatöltését, a mentést és a kör-tiltást is).

local pickerMode = nil   -- 'car' | 'ped' | nil

local CLASS_LABEL = {
    hyper = 'Hiperautó', sport = 'Sport', wagon = 'Kombi',
    suv = 'SUV', muscle = 'Muscle', cop = 'Rendőrautó',
}

local function busy()
    -- ne nyíljon meg, ha épp más UI/menü aktív, vagy kör/verseny van
    if HP_InRound and HP_InRound() then
        Notify('Kör vagy verseny közben a menü nem használható.')
        return true
    end
    if (HP_TuningOpen and HP_TuningOpen()) or (MenuIsOpen and MenuIsOpen()) then
        return true
    end
    return false
end

local function closePicker()
    if not pickerMode then return end
    pickerMode = nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'pk:close' })
end

-- ───────────── Autóválasztó ─────────────

local function buildCarItems()
    local items, seen = {}, {}
    local function add(c, copTag)
        if not c or not c.model or seen[c.model] then return end
        seen[c.model] = true
        items[#items + 1] = {
            id = c.model,
            label = c.label or c.model,
            desc = copTag or CLASS_LABEL[c.class] or 'Autó',
        }
    end
    for _, c in ipairs(Config.RacerCars or {}) do add(c) end
    for _, c in ipairs(Config.CopCars or {})   do add(c, 'Rendőrautó') end
    return items
end

local function openCarMenu()
    if busy() then return end
    pickerMode = 'car'
    SendNUIMessage({
        action = 'pk:open', kicker = 'HOT PURSUIT', title = 'Autóválasztó',
        items = buildCarItems(),
    })
    SetNuiFocus(true, true)
end

-- ───────────── Ped-választó ─────────────

local function buildPedItems()
    local items = {}
    -- elöl: a teljes karakterkészítő megnyitása
    if GetResourceState('hp_karakter') == 'started' then
        items[#items + 1] = { id = '__creator__', label = '🧍 Karakterkészítő', desc = 'Saját karakter testreszabása' }
    end
    for _, p in ipairs(Config.PedMenu or {}) do
        items[#items + 1] = { id = p.model, label = p.label or p.model, desc = p.cat or 'Ped' }
    end
    return items
end

local function openPedMenu()
    if busy() then return end
    pickerMode = 'ped'
    SendNUIMessage({
        action = 'pk:open', kicker = 'KARAKTER', title = 'Ped-választó',
        items = buildPedItems(),
    })
    SetNuiFocus(true, true)
end

-- ───────────── NUI visszahívások ─────────────

RegisterNUICallback('pk:pick', function(d, cb)
    cb({})
    local mode = pickerMode
    local id = d and d.id
    closePicker()
    if not id or not mode then return end
    if mode == 'car' then
        ExecuteCommand('car ' .. id)
    elseif mode == 'ped' then
        if id == '__creator__' then
            ExecuteCommand('karakter')
        elseif id == '__self__' then
            ExecuteCommand('ped')
        else
            ExecuteCommand('ped ' .. id)
        end
    end
end)

RegisterNUICallback('pk:close', function(_, cb)
    cb({})
    closePicker()
end)

-- ───────────── parancsok + billentyűk ─────────────

RegisterCommand('autok', openCarMenu, false)
RegisterCommand('auto', openCarMenu, false)
RegisterCommand('pedek', openPedMenu, false)
RegisterKeyMapping('autok', 'Autóválasztó menü', 'keyboard', Config.CarMenuKey or 'F5')
RegisterKeyMapping('pedek', 'Ped-választó menü', 'keyboard', Config.PedMenuKey or 'F7')

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    TriggerEvent('chat:addSuggestion', '/autok', 'Autóválasztó menü (' .. (Config.CarMenuKey or 'F5') .. ')')
    TriggerEvent('chat:addSuggestion', '/pedek', 'Ped-választó menü (' .. (Config.PedMenuKey or 'F7') .. ')')
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then closePicker() end
end)
