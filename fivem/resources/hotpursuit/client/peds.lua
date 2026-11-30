-- /ped <modell>  – ped (karaktermodell) felvétele; elmentődik, halál és kör után is megmarad
-- /ped           – vissza a saját karakteredre (a /karakter-ben elkészítettre)
-- Működik a GTA-s pedekkel (pl. a_c_chimp, s_m_y_cop_01) és a hp_peds-be tett add-on pedekkel is.

local KVP = 'hp_ped'

local function loadModel(hash)
    RequestModel(hash)
    local t = GetGameTimer()
    while not HasModelLoaded(hash) do
        if GetGameTimer() - t > 15000 then return false end
        Wait(10)
    end
    return true
end

local function setPed(name)
    local hash = GetHashKey(name)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then return false end
    if GetEntityModel(PlayerPedId()) == hash then return true end
    if not loadModel(hash) then return false end
    local ped = PlayerPedId()
    local hp, armor = GetEntityHealth(ped), GetPedArmour(ped)
    SetPlayerModel(PlayerId(), hash)
    SetModelAsNoLongerNeeded(hash)
    ped = PlayerPedId()
    SetPedDefaultComponentVariation(ped)
    SetEntityHealth(ped, math.max(hp, 101))
    SetPedArmour(ped, armor)
    return true
end

-- a main.lua applyLook-ja hívja: ha van mentett ped, azt teszi rá
function HP_ApplyChosenPed()
    local name = GetResourceKvpString(KVP)
    if not name or name == '' then return false end
    if setPed(name) then return true end
    DeleteResourceKvp(KVP)   -- már nem létező modell → elfelejtjük
    return false
end

RegisterCommand('ped', function(_, args)
    if HP_InRound() then Notify('Kör vagy verseny közben ez nem használható.') return end
    local name = (args[1] or ''):lower()
    if name == '' or name == 'alap' then
        DeleteResourceKvp(KVP)
        local ok = pcall(function() return exports.hp_karakter:applySaved() end)
        Notify(ok and 'Visszaváltottál a saját karakteredre.' or 'Ped törölve. Használd a /karakter parancsot.')
        return
    end
    Notify('Ped betöltése: ' .. name .. ' ...')
    if setPed(name) then
        SetResourceKvp(KVP, name)
        Notify('Ped beállítva: ' .. name .. ' (vissza: /ped)')
    else
        Notify('Nincs ilyen ped: ' .. name)
    end
end, false)

TriggerEvent('chat:addSuggestion', '/ped', 'Ped (karaktermodell) felvétele; üresen = vissza a saját karakteredre', {
    { name = 'modell', help = 'pl. a_c_chimp, s_m_y_cop_01, vagy egy add-on ped neve' },
})
