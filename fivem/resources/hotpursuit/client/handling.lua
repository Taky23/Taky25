-- Saját handling ráhúzása egy autóra, menet közben (nem kell hozzá handling.meta).

-- A sebesség-sapkát (SetVehicleMaxSpeed) a motor-tuning (engine upgrade) törölheti,
-- ezért járművenként eltároljuk, és folyamatosan újrahúzzuk.
HP_SpeedCaps = HP_SpeedCaps or {}   -- [vehHandle] = kmh

-- Egy jármű sebesség-sapkájának (újra)húzása
function HP_EnforceSpeedCap(veh, kmh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return end
    kmh = kmh or HP_SpeedCaps[veh]
    if not kmh then return end
    HP_SpeedCaps[veh] = kmh
    SetVehicleMaxSpeed(veh, kmh / 3.6)
end

function ApplyHandling(veh, h)
    if not h or not DoesEntityExist(veh) then return end
    for field, value in pairs(h) do
        -- a topSpeedKmh külön megy (SetVehicleMaxSpeed), a bikeTune pedig a
        -- motor-specifikus CBikeHandlingData-ba (lentebb)
        if field ~= 'topSpeedKmh' and field ~= 'bikeTune' then
            if field:sub(1, 3) == 'vec' and type(value) == 'table' then
                SetVehicleHandlingVector(veh, 'CHandlingData', field, vector3(value[1] + 0.0, value[2] + 0.0, value[3] + 0.0))
            elseif field:sub(1, 1) == 'n' then
                SetVehicleHandlingInt(veh, 'CHandlingData', field, math.floor(value))
            else
                SetVehicleHandlingFloat(veh, 'CHandlingData', field, value + 0.0)
            end
        end
    end
    -- Motor-specifikus handling: a dőlés/egyensúly a CBikeHandlingData-ban van,
    -- NEM a CHandlingData-ban – így a motor valódi motor-handlinget kap, nem autóét.
    if h.bikeTune then
        for field, value in pairs(h.bikeTune) do
            SetVehicleHandlingFloat(veh, 'CBikeHandlingData', field, value + 0.0)
        end
    end
    if h.topSpeedKmh then
        HP_EnforceSpeedCap(veh, h.topSpeedKmh)
    end
end

-- Folyamatos kényszerítés: ha a tuning / respawn / bármi letörölte a sapkát,
-- az aktuális járműre rendszeresen visszahúzzuk (így tuninggal se megy többet).
CreateThread(function()
    while true do
        local veh = GetVehiclePedIsIn(PlayerPedId(), false)
        if veh ~= 0 and HP_SpeedCaps[veh] then
            SetVehicleMaxSpeed(veh, HP_SpeedCaps[veh] / 3.6)
            Wait(500)
        else
            Wait(1000)
        end
    end
end)

-- Megszűnt járművek takarítása (ne hízzon a tábla)
CreateThread(function()
    while true do
        Wait(30000)
        for veh in pairs(HP_SpeedCaps) do
            if not DoesEntityExist(veh) then HP_SpeedCaps[veh] = nil end
        end
    end
end)
