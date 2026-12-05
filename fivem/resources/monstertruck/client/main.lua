-- ╔══════════════════════════════════════════════════════════════╗
-- ║  MONSTER TRUCK LEHÍVÓ                                          ║
-- ║  /monster            -> alap Liberator monster truck           ║
-- ║  /monster <név>      -> konkrét modell (lásd lentebb)          ║
-- ║  /monster list       -> elérhető modellek listája a chatben    ║
-- ╚══════════════════════════════════════════════════════════════╝

-- Elérhető base-game monster / nagykerekű modellek (alias -> model)
local MODELS = {
    ['liberator'] = 'monster',    -- klasszikus Liberator (ez az alapértelmezett)
    ['monster']   = 'monster',
    ['apocalypse']= 'monster3',   -- Apocalypse Sasquatch
    ['future']    = 'monster4',   -- Future Shock Sasquatch
    ['nightmare'] = 'monster5',   -- Nightmare Sasquatch
    ['marshall']  = 'marshall',   -- Marshall monster truck
    ['cliffhanger']= 'cliffhanger',-- (motor nagy kerékkel, bónusz)
}
local DEFAULT = 'monster'

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, true)
end

local function spawnMonster(model)
    local hash = GetHashKey(model)
    if not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then
        notify('~r~Ismeretlen modell: ' .. model)
        return
    end

    RequestModel(hash)
    local t0 = GetGameTimer()
    while not HasModelLoaded(hash) do
        Wait(10)
        if GetGameTimer() - t0 > 10000 then
            notify('~r~Nem sikerült betölteni a modellt: ' .. model)
            return
        end
    end

    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    -- a játékos elé, kicsit arrébb, hogy ne egymásba spawnoljon
    local fwd = (heading + 0.0) * math.pi / 180.0
    local x = pos.x - math.sin(fwd) * 5.0
    local y = pos.y + math.cos(fwd) * 5.0

    local veh = CreateVehicle(hash, x, y, pos.z + 1.0, heading, true, false)
    SetVehicleOnGroundProperly(veh)
    SetVehicleHasBeenOwnedByPlayer(veh, true)
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleNeedsToBeHotwired(veh, false)
    SetVehRadioStation(veh, 'OFF')

    -- rendszám
    SetVehicleNumberPlateText(veh, 'MONSTER')

    -- a játékos beül a vezetőülésbe
    TaskWarpPedIntoVehicle(ped, veh, -1)

    SetModelAsNoLongerNeeded(hash)
    notify('~g~Monster truck lehívva! ~w~(' .. model .. ')')
end

RegisterCommand('monster', function(_, args)
    local arg = (args[1] or ''):lower()

    if arg == 'list' then
        local names = {}
        for alias, _ in pairs(MODELS) do names[#names + 1] = alias end
        table.sort(names)
        notify('~y~Monster modellek: ~w~' .. table.concat(names, ', '))
        return
    end

    local model = DEFAULT
    if arg ~= '' then
        model = MODELS[arg] or arg   -- ismert alias, vagy nyers model-név
    end
    spawnMonster(model)
end, false)

-- Súgó megjelenítése induláskor (csak a konzolban)
CreateThread(function()
    Wait(1000)
    print('[monstertruck] /monster  | /monster <nev>  | /monster list')
end)
