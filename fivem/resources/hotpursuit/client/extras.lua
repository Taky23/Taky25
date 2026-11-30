-- Traffipaxok: villanás, mért sebesség, rekord

local snapped, blips, cooldown = {}, {}, {}
local flashUntil = 0

local function camPos(i, cam)
    return snapped[i] or vector3(cam.x, cam.y, cam.z)
end

RegisterNetEvent('hp:camResult', function(id, kmh, record, holder, isNew)
    local cam = Config.SpeedCams[id]
    if not cam then return end
    if isNew then
        Notify(('TRAFFIPAX – %s: %d km/h  ÚJ REKORD!'):format(cam.name, kmh))
    else
        Notify(('TRAFFIPAX – %s: %d km/h  (rekord: %d km/h, %s)'):format(cam.name, kmh, record, holder))
    end
end)

CreateThread(function()
    for i, cam in ipairs(Config.SpeedCams or {}) do
        local b = AddBlipForCoord(cam.x, cam.y, cam.z)
        SetBlipSprite(b, 184)
        SetBlipColour(b, 1)
        SetBlipScale(b, 0.7)
        SetBlipAsShortRange(b, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(HuFix('Traffipax: ' .. cam.name))
        EndTextCommandSetBlipName(b)
        blips[i] = b
    end
    while true do
        local now = GetGameTimer()
        local sleep = 250
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            local p = GetEntityCoords(veh)
            for i, cam in ipairs(Config.SpeedCams or {}) do
                local c = camPos(i, cam)
                local d = #(p - c)
                if not snapped[i] and d < 350.0 then
                    local found, np = GetClosestVehicleNode(cam.x, cam.y, cam.z, 1, 3.0, 0)
                    if found then
                        snapped[i] = np
                        if blips[i] and DoesBlipExist(blips[i]) then SetBlipCoords(blips[i], np.x, np.y, np.z) end
                    end
                end
                if d < 120.0 then sleep = 0 end
                if d < 12.0 and (cooldown[i] or 0) < now then
                    local kmh = math.floor(GetEntitySpeed(veh) * 3.6 + 0.5)
                    if kmh >= (Config.SpeedCamMin or 50) then
                        cooldown[i] = now + 15000
                        flashUntil = now + 300
                        PlaySoundFrontend(-1, 'Camera_Shoot', 'Phone_Soundset_Franklin', true)
                        TriggerServerEvent('hp:cam', i, kmh)
                    end
                end
            end
        end
        if flashUntil > now then
            sleep = 0
            local a = math.floor(220 * (flashUntil - now) / 300)
            DrawRect(0.5, 0.5, 1.0, 1.0, 255, 255, 255, a)
        end
        Wait(sleep)
    end
end)

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    TriggerEvent('chat:addSuggestion', '/toplista', 'Örök ranglista')
    TriggerEvent('chat:addSuggestion', '/traffipax', 'Traffipax-rekordok')
    TriggerEvent('chat:addSuggestion', '/palyak', 'Versenypályák listája')
    TriggerEvent('chat:addSuggestion', '/verseny', 'Verseny indítása', { { name = 'pálya', help = 'a /palyak listából' } })
    TriggerEvent('chat:addSuggestion', '/palya', 'Pályaépítés', { { name = 'parancs', help = 'uj <név> | cp | visszavon | mentes | megse' } })
    TriggerEvent('chat:addSuggestion', '/kiszall', 'Kiszállás a versenyből')
    TriggerEvent('chat:addSuggestion', '/palyatorles', 'Pálya törlése', { { name = 'pálya', help = 'név' } })
end)
