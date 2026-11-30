-- ID-rendszer: nyomva tartott gombra ID és név a fejek fölött + lista; saját ID mindig a sarokban

local showing = false
local list = {}

RegisterCommand('+hp_ids', function()
    showing = true
    TriggerServerEvent('hp:ids:get')
end, false)
RegisterCommand('-hp_ids', function() showing = false end, false)
RegisterKeyMapping('+hp_ids', 'ID-k mutatása (nyomva tartva)', 'keyboard', Config.IdKey or 'U')

RegisterNetEvent('hp:ids:list', function(l) list = l or {} end)

local function draw3d(x, y, z, text, scale)
    local onScreen, sx, sy = World3dToScreen2d(x, y, z)
    if not onScreen then return end
    SetTextFont(4)
    SetTextScale(scale, scale)
    SetTextColour(255, 255, 255, 240)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(HuFix(text))
    EndTextCommandDisplayText(sx, sy)
end

CreateThread(function()
    while true do
        local myId = GetPlayerServerId(PlayerId())
        if Config.ShowOwnId ~= false then
            DrawTxt(0.985 - 0.05, 0.012, 0.38, ('ID: %d'):format(myId), 255, 255, 255, 200, false, 4)
        end
        if showing then
            local me = GetEntityCoords(PlayerPedId())
            for _, pl in ipairs(GetActivePlayers()) do
                local ped = GetPlayerPed(pl)
                if DoesEntityExist(ped) then
                    local c = GetEntityCoords(ped)
                    local d = #(c - me)
                    if d < 60.0 and (pl == PlayerId() or HasEntityClearLosToEntity(PlayerPedId(), ped, 17)) then
                        local scale = math.max(0.3, 0.55 - d * 0.004)
                        local sid = GetPlayerServerId(pl)
                        draw3d(c.x, c.y, c.z + 1.1, ('[%d] %s'):format(sid, GetPlayerName(pl)), scale)
                    end
                end
            end
            -- lista a jobb oldalon
            local x, y = 0.86, 0.22
            DrawRect(x + 0.06, y + 0.012 + (#list + 1) * 0.0135, 0.14, 0.03 + (#list + 1) * 0.027, 0, 0, 0, 160)
            DrawTxt(x, y, 0.42, ('Fent vannak (%d)'):format(#list), 255, 200, 0, 255, false, 4)
            for i, p in ipairs(list) do
                local self = p.id == myId
                DrawTxt(x, y + i * 0.027, 0.38, ('%d  –  %s'):format(p.id, p.name),
                    self and 120 or 255, self and 220 or 255, 255, 255, false, 4)
            end
        end
        Wait(0)
    end
end)
