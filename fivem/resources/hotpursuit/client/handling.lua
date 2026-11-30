-- Saját handling ráhúzása egy autóra, menet közben (nem kell hozzá handling.meta).

function ApplyHandling(veh, h)
    if not h or not DoesEntityExist(veh) then return end
    for field, value in pairs(h) do
        if field ~= 'topSpeedKmh' then
            if field:sub(1, 3) == 'vec' and type(value) == 'table' then
                SetVehicleHandlingVector(veh, 'CHandlingData', field, vector3(value[1] + 0.0, value[2] + 0.0, value[3] + 0.0))
            elseif field:sub(1, 1) == 'n' then
                SetVehicleHandlingInt(veh, 'CHandlingData', field, math.floor(value))
            else
                SetVehicleHandlingFloat(veh, 'CHandlingData', field, value + 0.0)
            end
        end
    end
    if h.topSpeedKmh then
        SetVehicleMaxSpeed(veh, h.topSpeedKmh / 3.6)
    end
end
