-- ════════════════════════════════════════════════════════════════
--  Ford Mustang GT (rmodmustang) handling-javítás
--  A kocsi saját handling.meta-ja "csúszós" volt. Ez a script a
--  modell alapján RÁERŐLTETI a jó, tapadós (flotta-menekülő) handlinget,
--  folyamatosan újra, így SOHA nem tud visszaállni a csúszósra –
--  bárhogyan is spawnolod (autóválasztó, admin, parancs).
--
--  Ha több modellnevet is használsz ugyanarra a Mustangra, csak vedd
--  fel a MODELS listába (kisbetűvel).
-- ════════════════════════════════════════════════════════════════

local MODELS = {
    'rmodmustang',
}

-- Jó, tapadós menekülő-handling (egyezik a hotpursuit arcade 'racer' lock
-- értékeivel + stabilizáló finomhangolás, hogy ne törjön ki a fara).
local FLOATS = {
    fMass                        = 1720.0,
    fInitialDriveForce           = 0.60,
    fInitialDriveMaxFlatVel      = 245.0,
    fDriveInertia                = 1.0,
    fDriveBiasFront              = 0.16,   -- enyhe első hajtás -> stabil, de RWD-érzet
    fClutchChangeRateScaleUpShift   = 5.2,
    fClutchChangeRateScaleDownShift = 5.2,
    fTractionCurveMax            = 3.75,   -- sok tapadás (nem csúszik)
    fTractionCurveMin            = 3.45,
    fTractionCurveLateral        = 25.5,
    fTractionBiasFront           = 0.47,   -- kicsit több hátsó tapadás a kitörés ellen
    fLowSpeedTractionLossMult    = 0.18,
    fTractionLossMult            = 0.38,
    fBrakeForce                  = 2.45,
    fBrakeBiasFront              = 0.55,
    fHandBrakeForce              = 0.70,
    fSteeringLock                = 40.0,
}

local hashes = {}
for _, m in ipairs(MODELS) do hashes[GetHashKey(m)] = true end

local function applyFix(veh)
    for field, value in pairs(FLOATS) do
        SetVehicleHandlingFloat(veh, 'CHandlingData', field, value + 0.0)
    end
end

CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= 0 and hashes[GetEntityModel(veh)] then
            applyFix(veh)
            sleep = 1500   -- benne ülünk: ritkábban, de folyamatosan újraerőltetjük
        end
        Wait(sleep)
    end
end)
