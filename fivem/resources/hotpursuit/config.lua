Config = {}

-- ═══════════════════════════════════════════════════════════════
--  KÖR BEÁLLÍTÁSOK
-- ═══════════════════════════════════════════════════════════════
Config.RoundSeconds        = 300   -- egy kör hossza (5 perc)
Config.CountdownSeconds    = 5     -- visszaszámlálás a kör elején
Config.CopDelaySeconds     = 3     -- ennyivel később indulhatnak a rendőrök (0 = egyszerre)
Config.BetweenRoundsSeconds = 20   -- szünet két kör között
Config.AutoNextRound       = false -- true = a kör végén magától indul a következő; false = csak paranccsal (/uldozes)

Config.CopSpawnMin         = 120   -- rendőrök kezdő távolsága a versenyzőktől (méter)
Config.CopSpawnMax         = 200
Config.CopRespawnMin       = 120   -- ha egy rendőr meghal, ilyen messze éled újra
Config.CopRespawnMax       = 200

Config.PingSeconds         = 30    -- ennyi másodpercenként villan fel a versenyzők helye a rendőröknél
Config.CopNearRange        = 180.0 -- ennyi méteren belül a rendőr folyamatosan látja a versenyzőt a térképen

-- Lebukás (BUSTED): ha a versenyző a rendőr közelében szinte áll, ennyi idő alatt elkapják
Config.BustRadius          = 10.0  -- méter
Config.BustSpeed           = 4.0   -- m/s (kb. 14 km/h) alatt számít „állónak”
Config.BustSeconds         = 3.0

Config.Points = {
    Bust   = 150,  -- rendőr: egy elkapásért
    Escape = 200,  -- versenyző: ha túléli a kört (plusz 1 pont / túlélt mp)
    CopWin = 100,  -- minden rendőr kapja, ha mindenkit elkaptak
}

Config.DisableRadio = true     -- rádió és zeneválasztó kikapcsolva az autókban
Config.CarSounds    = true     -- az autók a configban megadott motorhangot kapják
Config.DisableWorldMusic = true -- épületekben szóló rádiók, klubzene, repülési és körözési zene kikapcsolva
Config.IdKey        = 'U'      -- ezt nyomva tartva látszanak az ID-k (a FiveM beállításaiban átállítható)
Config.ShowOwnId    = true     -- a saját ID mindig látszik a jobb felső sarokban
Config.Speedometer  = true     -- km/h kijelző a képernyő jobb alsó részén
Config.Weather      = 'EXTRASUNNY' -- alap időjárás (eső nélkül); /idojaras paranccsal állítható
Config.NoNPCs       = true     -- nincsenek gyalogosok és forgalom
Config.NoParkedCars = false    -- true = a parkoló autók is eltűnnek

-- Tuning-telepek (csak külső tuning; körön kívül használható)
Config.TuningShops = {
    { name = 'LS Customs – Burton',  x = -337.4,  y = -136.9,  z = 39.0 },
    { name = 'LS Customs – La Mesa', x = 731.8,   y = -1088.9, z = 22.2 },
    { name = 'LS Customs – reptér',  x = -1155.0, y = -2007.0, z = 13.2 },
    { name = 'Benny\'s',             x = -205.6,  y = -1312.6, z = 31.3 },
    { name = 'Paleto Bay',           x = 110.8,   y = 6626.4,  z = 31.8 },
    { name = 'Harmony',              x = 1175.3,  y = 2640.0,  z = 37.8 },
}

Config.ShowTuningMarker = false   -- false = a tuning-telep jelölője nem látszik (csak a felirat)

-- Garázsos NPC-k (E gomb, vagy Alt, ha fent van az ox_target)
--   x, y, z, heading = hol álljon a garázsos (a /koord paranccsal kiolvasható)
--   spawn            = hova álljon ki a lehívott autó (ott is /koord, autóban ülve)
-- Új garázs: másold le az egész { ... }, sort, és írd át a számokat.
Config.Garages = {
    { name = 'Legion Square garázs', ped = 's_m_y_valet_01', x = 216.1, y = -808.8, z = 30.7, heading = 127.1,
      spawn = { x = 225.7, y = -807.3, z = 30.6, heading = 283.2 } },
    { name = 'Grove Street garázs', ped = 's_m_y_valet_01', x = -213.7, y = -1690.0, z = 34.0, heading = 175.6,
      spawn = { x = -222.2, y = -1700.3, z = 34.1, heading = 75.5 } },
    { name = 'Vinewood garázs', ped = 's_m_y_valet_01', x = 362.4, y = 295.1, z = 103.5, heading = 250.4,
      spawn = { x = 375.9, y = 287.7, z = 103.2, heading = 80.8 } },
    { name = 'Sandy Shores garázs', ped = 's_m_y_valet_01', x = 1893.4, y = 3712.0, z = 32.8, heading = 89.6,
      spawn = { x = 1886.2, y = 3711.5, z = 32.9, heading = 194.3 } },
    { name = 'Paleto Bay garázs', ped = 's_m_y_valet_01', x = 106.9, y = 6613.9, z = 32.0, heading = 228.0,
      spawn = { x = 115.7, y = 6606.1, z = 31.9, heading = 231.2 } },
    { name = 'Paleto erdő garázs', ped = 's_m_y_valet_01', x = -769.6, y = 5594.0, z = 33.5, heading = 168.5,
      spawn = { x = -773.6, y = 5579.7, z = 33.5, heading = 163.1 } },
    { name = 'Banham Canyon garázs', ped = 's_m_y_valet_01', x = -3020.9, y = 89.3, z = 11.6, heading = 319.1,
      spawn = { x = -3019.4, y = 95.5, z = 11.6, heading = 359.7 } },
    { name = 'Pacific Bluffs garázs', ped = 's_m_y_valet_01', x = -2032.1, y = -463.7, z = 11.4, heading = 48.7,
      spawn = { x = -2042.0, y = -462.5, z = 11.3, heading = 259.0 } },
    { name = 'Vespucci garázs', ped = 's_m_y_valet_01', x = -695.8, y = -1100.0, z = 14.5, heading = 210.2,
      spawn = { x = -692.2, y = -1107.8, z = 14.5, heading = 204.3 } },
}


-- Traffipaxok: a leggyorsabb áthaladás rekordként mentődik (a játék a legközelebbi útra igazítja)
-- Saját traffipax: /koord paranccsal kiolvasott hely, név megadásával.
Config.SpeedCamMin = 50   -- km/h alatt nem mér
Config.SpeedCams = {
    { name = 'Legion Square',       x = 215.0,   y = -860.0,  z = 30.0 },
    { name = 'Vinewood Boulevard',  x = 300.0,   y = 190.0,   z = 104.0 },
    { name = 'Grove Street',        x = -100.0,  y = -1600.0, z = 31.0 },
    { name = 'Del Perro',           x = -1380.0, y = -560.0,  z = 30.0 },
    { name = 'Pacific Bluffs',      x = -2050.0, y = -380.0,  z = 11.0 },
    { name = 'Zancudo híd',         x = -2550.0, y = 2300.0,  z = 33.0 },
    { name = 'Route 68',            x = 1200.0,  y = 2650.0,  z = 38.0 },
    { name = 'Senora autópálya',    x = 2600.0,  y = 3000.0,  z = 44.0 },
    { name = 'Tataviam autópálya',  x = 2500.0,  y = -400.0,  z = 93.0 },
    { name = 'Paleto Bay',          x = -150.0,  y = 6350.0,  z = 31.0 },
}

-- Sprintverseny
Config.RaceCountdown   = 5     -- visszaszámlálás (mp)
Config.RaceTimeout     = 600   -- ennyi mp után a verseny magától véget ér
Config.RaceCpRadius    = 12.0  -- ennyi méteren belül számít áthaladásnak
Config.RacePoints      = { 100, 60, 40 }  -- 1., 2., 3. helyezés pontjai
Config.RaceFinishPoints = 20   -- célba érésért mindenkinek

-- Gyülekező hely a körök között (Legion Square)
Config.Lobby = { x = 215.8, y = -810.1, z = 30.7, heading = 157.0 }
Config.LobbyPed  = 'a_m_y_motox_01'
Config.RacerPed  = 'a_m_y_motox_01'
Config.CopPed    = 's_m_y_hwaycop_01'

-- ═══════════════════════════════════════════════════════════════
--  MENÜK (NUI választók) – billentyűk és a ped-választó listája
--    Autóválasztó: a Config.RacerCars + Config.CopCars listából épül.
--    Ped-választó:  az alábbi Config.PedMenu listából.
--    model = a ped spawn-neve;  cat = kategória-felirat a kártyán
-- ═══════════════════════════════════════════════════════════════
Config.CarMenuKey = 'F5'   -- autóválasztó menü (átállítható a FiveM beállításokban is)
Config.PedMenuKey = 'F7'   -- ped-választó menü

Config.PedMenu = {
    { label = 'Saját karakter (vissza)', model = '__self__',             cat = 'Alap' },
    { label = 'Freemode férfi',          model = 'mp_m_freemode_01',     cat = 'Alap' },
    { label = 'Freemode nő',             model = 'mp_f_freemode_01',     cat = 'Alap' },
    -- add-on pedek (hp_peds)
    { label = 'Cyberpunk lány',          model = 'Cyberpunk_Girl',       cat = 'Add-on' },
    { label = 'Liana – Gamer GF',        model = 'Liana_GamerGirlfriend',cat = 'Add-on' },
    -- főszereplők
    { label = 'Michael',                 model = 'player_zero',          cat = 'Főszereplő' },
    { label = 'Franklin',                model = 'player_one',           cat = 'Főszereplő' },
    { label = 'Trevor',                  model = 'player_two',           cat = 'Főszereplő' },
    -- rendőrség / hatóság
    { label = 'Rendőr',                  model = 's_m_y_cop_01',         cat = 'Hatóság' },
    { label = 'Rendőrnő',                model = 's_f_y_cop_01',         cat = 'Hatóság' },
    { label = 'Autópálya-rendőr',        model = 's_m_y_hwaycop_01',     cat = 'Hatóság' },
    { label = 'FIB ügynök',              model = 's_m_m_fibsec_01',      cat = 'Hatóság' },
    { label = 'SWAT',                    model = 's_m_y_swat_01',        cat = 'Hatóság' },
    -- civilek / egyéb
    { label = 'Hipster férfi',           model = 'a_m_y_hipster_01',     cat = 'Civil' },
    { label = 'Hipster nő',              model = 'a_f_y_hipster_02',     cat = 'Civil' },
    { label = 'Üzletember',              model = 'a_m_y_business_01',    cat = 'Civil' },
    { label = 'Benny (szerelő)',         model = 'ig_benny',             cat = 'Egyéb' },
    { label = 'Csimpánz 🐒 (vicc)',       model = 'a_c_chimp',            cat = 'Egyéb' },
}

-- ═══════════════════════════════════════════════════════════════
--  KAMÉLEON FESTÉS (tuning-telep)
--  A gyári kaméleon-színek indexe build-függő:
--    régebbi FXServer buildeken 161-től, újabbakon (kb. b2612+) 223-tól.
--  Ha a kaméleon-színek rossz színt adnak / nem látszanak, állítsd át a
--  ChameleonBaseIndex-et (pl. 161 <-> 223), és/vagy csökkentsd a Count-ot.
--  (A ~62 gyári színhez nem kell letöltés; add-on színekhez vehicle_paint_ramps csomag kell.)
-- ═══════════════════════════════════════════════════════════════
--  A kaméleonhoz KELL a 'hp_chameleon' resource (vehicle_paint_ramps + gen9 meták),
--  és a szerveren GameBuild 2699+:  server.cfg -> sv_enforceGameBuild 2699
--  A 16 gyári kaméleon-szín a 223-as indextől indul.
Config.ChameleonBaseIndex = 223
Config.ChameleonNames = {
    'Monochrome', 'Night & Day', 'The Verlierer', 'Sprunk Extreme',
    'Vice City', 'Synthwave Nights', 'Four Seasons', 'Maisonette 9',
    'Bubblegum', 'Full Rainbow', 'Sunset', 'The Seven',
    'Kamen Rider', 'Chromatic Aberration', "It's Christmas!", 'Temperature',
}
Config.ChameleonCount = #Config.ChameleonNames

-- ═══════════════════════════════════════════════════════════════
--  HANDLING – arcade alap, realisztikusabb tapadással, gyorsabb autók, erősebb fékek
--  Kategóriánként, autónként a `tune` mezővel finomítható.
-- ═══════════════════════════════════════════════════════════════
Config.Handling = {
    -- Hiperautók: brutális gyorsulás és végsebesség, de figyelni kell rájuk
    hyper = {
        fMass = 1350.0, fInitialDragCoeff = 7.5, fPercentSubmerged = 85.0,
        fDriveBiasFront = 0.35, fInitialDriveForce = 0.535, fDriveInertia = 1.0,
        fInitialDriveMaxFlatVel = 191.0, fClutchChangeRateScaleUpShift = 4.0, fClutchChangeRateScaleDownShift = 4.0,
        fBrakeForce = 1.65, fBrakeBiasFront = 0.6, fHandBrakeForce = 0.65, fSteeringLock = 40.0,
        fTractionCurveMax = 3.15, fTractionCurveMin = 2.90, fTractionCurveLateral = 21.5,
        fTractionSpringDeltaMax = 0.12, fLowSpeedTractionLossMult = 0.35, fCamberStiffnesss = 0.0,
        fTractionBiasFront = 0.485, fTractionLossMult = 0.6,
        fSuspensionForce = 2.8, fSuspensionCompDamp = 1.4, fSuspensionReboundDamp = 2.2,
        fAntiRollBarForce = 1.0, fRollCentreHeightFront = 0.2, fRollCentreHeightRear = 0.2,
        topSpeedKmh = 300.0,
    },
    -- Sportautók: kiegyensúlyozott, jól driftel kézifékkel
    sport = {
        fMass = 1500.0, fInitialDragCoeff = 8.0, fPercentSubmerged = 85.0,
        fDriveBiasFront = 0.2, fInitialDriveForce = 0.439, fDriveInertia = 1.0,
        fInitialDriveMaxFlatVel = 171.0, fClutchChangeRateScaleUpShift = 3.5, fClutchChangeRateScaleDownShift = 3.5,
        fBrakeForce = 1.46, fBrakeBiasFront = 0.6, fHandBrakeForce = 0.7, fSteeringLock = 42.0,
        fTractionCurveMax = 2.95, fTractionCurveMin = 2.70, fTractionCurveLateral = 21.0,
        fTractionSpringDeltaMax = 0.12, fLowSpeedTractionLossMult = 0.5, fCamberStiffnesss = 0.0,
        fTractionBiasFront = 0.48, fTractionLossMult = 0.7,
        fSuspensionForce = 2.5, fSuspensionCompDamp = 1.3, fSuspensionReboundDamp = 2.0,
        fAntiRollBarForce = 0.9, fRollCentreHeightFront = 0.25, fRollCentreHeightRear = 0.25,
        topSpeedKmh = 265.0,
    },
    -- Kombi / limuzin: erős, de nehezebb
    wagon = {
        fMass = 1850.0, fInitialDragCoeff = 8.5, fPercentSubmerged = 85.0,
        fDriveBiasFront = 0.3, fInitialDriveForce = 0.428, fDriveInertia = 1.0,
        fInitialDriveMaxFlatVel = 166.0, fClutchChangeRateScaleUpShift = 3.5, fClutchChangeRateScaleDownShift = 3.5,
        fBrakeForce = 1.4, fBrakeBiasFront = 0.62, fHandBrakeForce = 0.7, fSteeringLock = 40.0,
        fTractionCurveMax = 2.90, fTractionCurveMin = 2.65, fTractionCurveLateral = 21.5,
        fTractionSpringDeltaMax = 0.12, fLowSpeedTractionLossMult = 0.45, fCamberStiffnesss = 0.0,
        fTractionBiasFront = 0.49, fTractionLossMult = 0.7,
        fSuspensionForce = 2.3, fSuspensionCompDamp = 1.3, fSuspensionReboundDamp = 2.0,
        fAntiRollBarForce = 0.9, fRollCentreHeightFront = 0.3, fRollCentreHeightRear = 0.3,
        topSpeedKmh = 255.0,
    },
    -- Sport-SUV: jó gyorsulás, magasabb súlypont, erős lökés
    suv = {
        fMass = 2000.0, fInitialDragCoeff = 9.0, fPercentSubmerged = 85.0,
        fDriveBiasFront = 0.45, fInitialDriveForce = 0.407, fDriveInertia = 1.0,
        fInitialDriveMaxFlatVel = 161.0, fClutchChangeRateScaleUpShift = 3.0, fClutchChangeRateScaleDownShift = 3.0,
        fBrakeForce = 1.34, fBrakeBiasFront = 0.62, fHandBrakeForce = 0.6, fSteeringLock = 38.0,
        fTractionCurveMax = 2.80, fTractionCurveMin = 2.55, fTractionCurveLateral = 21.5,
        fTractionSpringDeltaMax = 0.14, fLowSpeedTractionLossMult = 0.4, fCamberStiffnesss = 0.0,
        fTractionBiasFront = 0.5, fTractionLossMult = 0.65,
        fSuspensionForce = 2.2, fSuspensionCompDamp = 1.4, fSuspensionReboundDamp = 2.1,
        fAntiRollBarForce = 1.1, fRollCentreHeightFront = 0.35, fRollCentreHeightRear = 0.35,
        topSpeedKmh = 245.0,
    },
    -- Muscle: nagy nyomaték, hátsókerék-hajtás, gázra kicsit mozog a hátulja
    muscle = {
        fMass = 1600.0, fInitialDragCoeff = 8.5, fPercentSubmerged = 85.0,
        fDriveBiasFront = 0.0, fInitialDriveForce = 0.46, fDriveInertia = 1.0,
        fInitialDriveMaxFlatVel = 168.0, fClutchChangeRateScaleUpShift = 3.0, fClutchChangeRateScaleDownShift = 3.0,
        fBrakeForce = 1.28, fBrakeBiasFront = 0.62, fHandBrakeForce = 0.75, fSteeringLock = 40.0,
        fTractionCurveMax = 2.75, fTractionCurveMin = 2.50, fTractionCurveLateral = 21.5,
        fTractionSpringDeltaMax = 0.13, fLowSpeedTractionLossMult = 0.75, fCamberStiffnesss = 0.0,
        fTractionBiasFront = 0.49, fTractionLossMult = 0.75,
        fSuspensionForce = 2.2, fSuspensionCompDamp = 1.2, fSuspensionReboundDamp = 1.9,
        fAntiRollBarForce = 0.8, fRollCentreHeightFront = 0.3, fRollCentreHeightRear = 0.3,
        topSpeedKmh = 260.0,
    },
    -- Rendőr: ugyanaz a handling, mint a versenyautóké (sport), csak kicsit nehezebb (jobban lök)
    cop = {
        fMass = 1700.0, fInitialDragCoeff = 8.0, fPercentSubmerged = 85.0,
        fDriveBiasFront = 0.2, fInitialDriveForce = 0.439, fDriveInertia = 1.0,
        fInitialDriveMaxFlatVel = 171.0, fClutchChangeRateScaleUpShift = 3.5, fClutchChangeRateScaleDownShift = 3.5,
        fBrakeForce = 1.46, fBrakeBiasFront = 0.6, fHandBrakeForce = 0.7, fSteeringLock = 42.0,
        fTractionCurveMax = 2.95, fTractionCurveMin = 2.70, fTractionCurveLateral = 21.0,
        fTractionSpringDeltaMax = 0.12, fLowSpeedTractionLossMult = 0.5, fCamberStiffnesss = 0.0,
        fTractionBiasFront = 0.48, fTractionLossMult = 0.7,
        fSuspensionForce = 2.5, fSuspensionCompDamp = 1.3, fSuspensionReboundDamp = 2.0,
        fAntiRollBarForce = 0.9, fRollCentreHeightFront = 0.25, fRollCentreHeightRear = 0.25,
        topSpeedKmh = 265.0,
    },
    -- Motor: csak a "személyiség" mezők (súly, hajtás, rugózás) + motor-dőlés.
    -- A tapadás/fék/gyorsulás/végsebesség az arcade-kényszerből jön (Config.Arcade.bike),
    -- a dőlés pedig a CBikeHandlingData-ba megy (ApplyHandling bikeTune) – valódi motor-handling.
    bike = {
        fMass = 180.0, fInitialDragCoeff = 11.5, fPercentSubmerged = 70.0,
        fDriveBiasFront = 0.0, fDriveInertia = 1.0, fSteeringLock = 62.0,
        fHandBrakeForce = 1.3, fCamberStiffnesss = 0.0,
        fTractionBiasFront = 0.49, fTractionSpringDeltaMax = 0.15,
        fSuspensionForce = 2.4, fSuspensionCompDamp = 1.2, fSuspensionReboundDamp = 2.0,
        fAntiRollBarForce = 0.5, fRollCentreHeightFront = 0.3, fRollCentreHeightRear = 0.3,
        bikeTune = {
            fLeanFwdCOMMult = 0.70, fLeanFwdForceMult = 0.75,
            fLeanBackCOMMult = 0.70, fLeanBackForceMult = 0.75,
            fMaxBankAngle = 62.0, fFullAnimAngle = 55.0,
            fDesLeanReturnFrac = 0.28, fStickLeanMult = 5.00,
            fBrakingStabilityMult = 5.00, fInAirSteerMult = 6.00,
            fWheelieBalancePoint = -4.0, fStoppieBalancePoint = 40.0,
        },
        topSpeedKmh = 230.0,
    },
}

-- ═══════════════════════════════════════════════════════════════
--  ARCADE-KÉNYSZER (szerep szerint felülírja a per-car tune magját)
--  Így MINDEN menekülő egyforma tempójú/tapadású lesz (csak apró eltérés
--  marad: súly, hajtáselosztás, kormány, rugózás), a zsaruk pedig
--  gyorsabbak egyenesben (250), de rosszabb kanyar + fék → megmarad a
--  dinamika: egyenesben utolérnek, kanyarban a menekülő nyer.
-- ═══════════════════════════════════════════════════════════════
Config.Arcade = {
    -- Menekülők: 230 km/h, BRUTÁL gyorsulás + erős fék + ragad a kanyarban (arcade)
    racer = {
        fInitialDriveForce = 0.60, fInitialDriveMaxFlatVel = 245.0,
        fClutchChangeRateScaleUpShift = 5.2, fClutchChangeRateScaleDownShift = 5.2,
        fTractionCurveMax = 3.75, fTractionCurveMin = 3.45, fTractionCurveLateral = 25.5,
        fLowSpeedTractionLossMult = 0.18, fTractionLossMult = 0.38,
        fBrakeForce = 2.45, fBrakeBiasFront = 0.55,
        topSpeedKmh = 230.0,
    },
    -- Zsaruk: 250 km/h, szintén erős gyorsulás/fék/kanyar, de egy hajszállal
    -- gyengébb kanyar + fék, mint a menekülőké -> megmarad a dinamika
    cop = {
        fInitialDriveForce = 0.62, fInitialDriveMaxFlatVel = 270.0,
        fClutchChangeRateScaleUpShift = 5.2, fClutchChangeRateScaleDownShift = 5.2,
        fTractionCurveMax = 3.40, fTractionCurveMin = 3.10, fTractionCurveLateral = 23.0,
        fLowSpeedTractionLossMult = 0.30, fTractionLossMult = 0.52,
        fBrakeForce = 2.05, fBrakeBiasFront = 0.60,
        topSpeedKmh = 250.0,
    },
    -- Motor: menekülő-tempó (230), MAX ARCADE – ragad mint a ragasztó, sínen
    -- megy a kanyarban, azonnal bedől, nem borul, irreális gyorsulás + fék.
    -- A végsebesség marad 230 (SetVehicleMaxSpeed) – azt NEM lépi túl.
    bike = {
        fInitialDriveForce = 1.35, fInitialDriveMaxFlatVel = 260.0,
        fClutchChangeRateScaleUpShift = 12.0, fClutchChangeRateScaleDownShift = 12.0,
        fTractionCurveMax = 8.50, fTractionCurveMin = 8.20, fTractionCurveLateral = 75.0,
        fLowSpeedTractionLossMult = 0.0, fTractionLossMult = 0.0,
        fBrakeForce = 7.00, fBrakeBiasFront = 0.50,
        topSpeedKmh = 230.0,
    },
}

-- ═══════════════════════════════════════════════════════════════
--  AUTÓK
--  model    = a letöltött autó spawn-neve (a vehicles.meta-ban a <modelName> értéke)
--  alt      = (nem kötelező) további lehetséges spawn-nevek; az első létező lesz használva
--  sound    = (nem kötelező) motorhang egy GTA-s autótól (mindenki ezt hallja)
--  fallback = GTA-s autó, ha a modell nincs betöltve
--  class    = handling kategória (lásd fent), tune = autóra szabott eltérések
-- ═══════════════════════════════════════════════════════════════
Config.RacerCars = {
    { label = 'BMW M3 Competition (G80)', model = 'pbbmwm3', sound = 'cypher',      fallback = 'cypher',   class = 'sport',
      tune = { fInitialDriveForce = 0.449, fDriveBiasFront = 0.0, fLowSpeedTractionLossMult = 0.6 } },
    { label = 'BMW M5 Touring',           model = 'bmwm5touring', sound = 'rhinehart',  fallback = 'rhinehart', class = 'wagon' },
    { label = 'Bugatti Bolide',           model = 'bolide', sound = 'thrax',     fallback = 'thrax',    class = 'hyper',
      tune = { fInitialDriveForce = 0.556, fMass = 1240.0, fTractionCurveMax = 3.25, topSpeedKmh = 310.0 } },
    { label = 'McLaren P1 GTR',           model = 'p1gtr', sound = 't20',        fallback = 't20',      class = 'hyper',
      tune = { fDriveBiasFront = 0.0, fTractionCurveLateral = 21.0, fTractionCurveMax = 3.2 } },
    { label = 'Koenigsegg Jesko',         model = 'jesko2020', sound = 'entityxf',  fallback = 'entityxf', class = 'hyper',
      tune = { fDriveBiasFront = 0.0, fInitialDriveMaxFlatVel = 196.0, fTractionCurveMax = 3.1, topSpeedKmh = 315.0 } },
    { label = 'Audi RS Q3 Mansory',       model = 'mansoryrsq3', sound = 'rocoto',       fallback = 'rocoto',   class = 'suv' },
    { label = 'Toyota Supra Mk5',         model = 'pbmk5', sound = 'jester4',        fallback = 'jester4',  class = 'sport',
      tune = { fDriveBiasFront = 0.0, fLowSpeedTractionLossMult = 0.6 } },
    { label = 'Toyota Supra Mk4',         model = 'supra94ff', sound = 'jester3',      fallback = 'jester3',  class = 'sport',
      tune = { fDriveBiasFront = 0.0, fInitialDriveForce = 0.428, fLowSpeedTractionLossMult = 0.65 } },
    { label = 'Porsche 911 GT3 RS',       model = 'comet2', sound = 'comet6',      fallback = 'comet6',   class = 'sport',
      tune = { fInitialDriveForce = 0.482, fDriveBiasFront = 0.0, fMass = 1450.0, fInitialDriveMaxFlatVel = 178.0,
               fTractionCurveMax = 3.15, fTractionCurveMin = 2.90, fTractionCurveLateral = 20.5,
               fBrakeForce = 1.71, fSteeringLock = 40.0, fLowSpeedTractionLossMult = 0.4, topSpeedKmh = 290.0 } },
    -- Obey 10F GT3 (tenfgt3) – versenyautó: brutális tapadás, erős fékek (GT3 jelleg)
    { label = 'Obey 10F GT3',             model = 'tenfgt3', sound = 't20',        fallback = 't20',      class = 'hyper',
      tune = { fDriveBiasFront = 0.1, fInitialDriveForce = 0.52, fInitialDriveMaxFlatVel = 188.0,
               fTractionCurveMax = 3.35, fTractionCurveMin = 3.05, fTractionCurveLateral = 22.5,
               fBrakeForce = 1.95, fSteeringLock = 40.0, fLowSpeedTractionLossMult = 0.3, topSpeedKmh = 288.0 } },
    -- Nissan Skyline R35 Widebody (ToraGTRWB) – összkerékhajtású GT-R, brutál tapadás
    { label = 'Nissan GT-R R35 Widebody', model = 'ToraGTRWB', sound = 'elegy2',   fallback = 'elegy2',   class = 'hyper',
      tune = { fDriveBiasFront = 0.4, fInitialDriveForce = 0.52, fInitialDriveMaxFlatVel = 188.0,
               fTractionCurveMax = 3.25, fTractionCurveMin = 3.00, fTractionCurveLateral = 22.0,
               fBrakeForce = 1.80, fLowSpeedTractionLossMult = 0.35, topSpeedKmh = 300.0 } },
    -- Audi A1 ABT (audia1abt) – kicsi, fürge, elsőkerék-hajtású hot hatch
    { label = 'Audi A1 ABT',              model = 'audia1abt', sound = 'sultan',    fallback = 'blista',   class = 'sport',
      tune = { fMass = 1200.0, fDriveBiasFront = 0.9, fInitialDriveForce = 0.40, fInitialDriveMaxFlatVel = 160.0,
               fSteeringLock = 45.0, fTractionCurveMax = 2.85, fLowSpeedTractionLossMult = 0.5, topSpeedKmh = 230.0 } },
    -- BMW M3 GTR E46 (NFS Most Wanted) – hátsókerék-hajtású versenyautó, erős tapadás
    { label = 'BMW M3 GTR E46 (NFS)',     model = 'm3gtr', sound = 'comet6',      fallback = 'comet6',   class = 'sport',
      tune = { fDriveBiasFront = 0.0, fInitialDriveForce = 0.49, fInitialDriveMaxFlatVel = 182.0,
               fTractionCurveMax = 3.10, fTractionCurveMin = 2.85, fTractionCurveLateral = 21.5,
               fBrakeForce = 1.80, fSteeringLock = 40.0, fLowSpeedTractionLossMult = 0.4, topSpeedKmh = 285.0 } },
    -- Ford Mustang GT (Rmod Customs) – amerikai izomautó, hátsókerék-hajtás
    -- Flotta-igazított menekülős handling (arcade racer-lock), csak az RWD-jelleg marad meg
    { label = 'Ford Mustang GT',          model = 'rmodmustang', sound = 'dominator', fallback = 'dominator', class = 'sport',
      tune = { fDriveBiasFront = 0.16, fSteeringLock = 40.0, fMass = 1720.0, fDriveInertia = 1.0,
               fTractionBiasFront = 0.47 } },
    -- Kawasaki ZX10R (zx10r) – sportmotor: brutális gyorsulás, magas végsebesség
    -- MOTOR: motor-handling (CBikeHandlingData dőlés), menekülő-tempó (230) arcade tapadással
    { label = 'Kawasaki ZX10R',           model = 'zx10r', sound = 'bati',       fallback = 'bati',     class = 'bike' },
    -- Mercedes-AMG GT63S 4-ajtós (2022) – V8 4MATIC+ összkerékhajtás
    -- A flotta többi kocsijával azonos handling (arcade lock), csak az AWD-jelleg marad meg (mint a Sultan RS)
    { label = 'Mercedes-AMG GT63S',       model = 'mercedesgt63samg2022wb', sound = 'coquette', fallback = 'coquette', class = 'sport',
      tune = { fDriveBiasFront = 0.45, fSteeringLock = 42.0 } },
    -- Mitsubishi Lancer Evo X Final Edition (esnevox) – összkerékhajtású rally-tuner
    -- A flotta többi kocsijával azonos handling (arcade lock), csak az AWD-jelleg marad meg (mint a Sultan RS)
    { label = 'Mitsubishi Lancer Evo X',  model = 'esnevox', sound = 'sultanrs', fallback = 'sultanrs', class = 'sport',
      tune = { fDriveBiasFront = 0.45, fSteeringLock = 42.0 } },
    -- Roxanne Custom widebody (rrroxannecustom) – hátsókerék-hajtású custom
    -- A flotta többi kocsijával azonos handling (arcade lock), csak az RWD-jelleg marad meg
    { label = 'Roxanne Custom',           model = 'rrroxannecustom', sound = 'sultanrs', fallback = 'sultanrs', class = 'sport',
      tune = { fDriveBiasFront = 0.0, fSteeringLock = 42.0 } },
    -- BMW 1M stance (1m) – hátsókerék-hajtású drift-tuner
    { label = 'BMW 1M',                   model = '1m', sound = 'sultanrs', fallback = 'sultanrs', class = 'sport',
      tune = { fDriveBiasFront = 0.0, fSteeringLock = 42.0 } },
    -- Nissan Silvia S13 (ns134) – hátsókerék-hajtású drift-tuner
    { label = 'Nissan Silvia S13',        model = 'ns134', sound = 'sultanrs', fallback = 'sultanrs', class = 'sport',
      tune = { fDriveBiasFront = 0.0, fSteeringLock = 42.0 } },
    -- BMW M3 E46 (hdxbmwe46) – hátsókerék-hajtású drift-tuner (az eredeti MONSTER hang helyett sport hang)
    { label = 'BMW M3 E46',               model = 'hdxbmwe46', sound = 'sultanrs', fallback = 'sultanrs', class = 'sport',
      tune = { fDriveBiasFront = 0.0, fSteeringLock = 42.0 } },

    -- ─── Karin tuner-autók (alapjátékos modellek, sok tuning-elem) ───
    -- Karin Sultan Classic (sultan3) – a "blobeye" Subaru Impreza WRX STI, összkerékhajtás, erős tapadás
    { label = 'Karin Sultan Classic',     model = 'sultan3', sound = 'sultan3',    fallback = 'sultan3',  class = 'sport',
      tune = { fDriveBiasFront = 0.45, fInitialDriveForce = 0.45, fInitialDriveMaxFlatVel = 172.0,
               fTractionCurveMax = 3.05, fTractionCurveMin = 2.80, fTractionCurveLateral = 21.5,
               fBrakeForce = 1.60, fSteeringLock = 42.0, fLowSpeedTractionLossMult = 0.4, topSpeedKmh = 258.0 } },
    -- Karin Sultan RS (sultanrs) – rally-szörny, összkerékhajtás, brutál gyorsulás és tapadás
    { label = 'Karin Sultan RS',          model = 'sultanrs', sound = 'sultanrs',  fallback = 'sultanrs', class = 'sport',
      tune = { fDriveBiasFront = 0.45, fInitialDriveForce = 0.49, fInitialDriveMaxFlatVel = 182.0,
               fTractionCurveMax = 3.20, fTractionCurveMin = 2.95, fTractionCurveLateral = 22.0,
               fBrakeForce = 1.75, fSteeringLock = 42.0, fLowSpeedTractionLossMult = 0.35, topSpeedKmh = 275.0 } },
    -- Karin Calico GTF (calico) – tuner coupe, összkerékhajtás, jó tapadás
    { label = 'Karin Calico GTF',         model = 'calico', sound = 'calico',     fallback = 'calico',   class = 'sport',
      tune = { fDriveBiasFront = 0.4, fInitialDriveForce = 0.47, fInitialDriveMaxFlatVel = 176.0,
               fTractionCurveMax = 3.10, fTractionCurveMin = 2.85, fTractionCurveLateral = 21.5,
               fBrakeForce = 1.65, fSteeringLock = 42.0, fLowSpeedTractionLossMult = 0.4, topSpeedKmh = 265.0 } },
    -- Karin Kuruma (kuruma) – Mitsubishi Evo jellegű, összkerékhajtás, stabil
    { label = 'Karin Kuruma',             model = 'kuruma', sound = 'kuruma',     fallback = 'kuruma',   class = 'sport',
      tune = { fDriveBiasFront = 0.45, fInitialDriveForce = 0.44, fInitialDriveMaxFlatVel = 170.0,
               fTractionCurveMax = 3.00, fTractionCurveMin = 2.78, fTractionCurveLateral = 21.5,
               fBrakeForce = 1.58, fSteeringLock = 42.0, fLowSpeedTractionLossMult = 0.4, topSpeedKmh = 255.0 } },
    -- Karin Sultan (sultan) – alap sedan, összkerékhajtás
    { label = 'Karin Sultan',             model = 'sultan', sound = 'sultan',     fallback = 'sultan',   class = 'sport',
      tune = { fDriveBiasFront = 0.45, fInitialDriveForce = 0.42, fInitialDriveMaxFlatVel = 166.0,
               fTractionCurveMax = 2.95, fTractionCurveMin = 2.72, fLowSpeedTractionLossMult = 0.45, topSpeedKmh = 250.0 } },
    -- Karin Futo GTX (futo2) – AE86 jellegű, hátsókerék-hajtás, driftelős
    { label = 'Karin Futo GTX',           model = 'futo2', sound = 'futo2',      fallback = 'futo2',    class = 'sport',
      tune = { fDriveBiasFront = 0.0, fInitialDriveForce = 0.42, fInitialDriveMaxFlatVel = 164.0,
               fTractionCurveMax = 2.80, fTractionCurveMin = 2.45, fTractionCurveLateral = 19.5,
               fHandBrakeForce = 0.85, fSteeringLock = 46.0, fLowSpeedTractionLossMult = 0.95, topSpeedKmh = 245.0 } },
    -- Karin Previon (previon) – 240SX jellegű, hátsókerék-hajtás, driftelős
    { label = 'Karin Previon',            model = 'previon', sound = 'previon',   fallback = 'previon',  class = 'sport',
      tune = { fDriveBiasFront = 0.0, fInitialDriveForce = 0.44, fInitialDriveMaxFlatVel = 168.0,
               fTractionCurveMax = 2.82, fTractionCurveMin = 2.48, fTractionCurveLateral = 19.5,
               fHandBrakeForce = 0.85, fSteeringLock = 46.0, fLowSpeedTractionLossMult = 0.95, topSpeedKmh = 250.0 } },
    -- Karin 190z (z190) – Datsun 240Z jellegű klasszikus, hátsókerék-hajtás, driftelős
    { label = 'Karin 190z',               model = 'z190', sound = 'z190',       fallback = 'z190',     class = 'sport',
      tune = { fDriveBiasFront = 0.0, fInitialDriveForce = 0.43, fInitialDriveMaxFlatVel = 166.0,
               fTractionCurveMax = 2.78, fTractionCurveMin = 2.45, fTractionCurveLateral = 19.0,
               fHandBrakeForce = 0.85, fSteeringLock = 46.0, fLowSpeedTractionLossMult = 1.0, topSpeedKmh = 248.0 } },
}

-- ═══════════════════════════════════════════════════════════════
--  KONTÉNERES (EXKLUZÍV) AUTÓK – csak feltöréssel szerezhetők meg,
--  játékosonként mindegyikből egy, és csak a megszerző garázsában jelennek meg.
-- ═══════════════════════════════════════════════════════════════
Config.ContainerCars = {
    rampbuggy = { label = 'Ramp Buggy',    model = 'dune4',     class = 'sport',
        tune = { fMass = 1900.0, fDriveBiasFront = 0.45, fInitialDriveMaxFlatVel = 165.0, topSpeedKmh = 245.0,
                 fSuspensionForce = 2.2, fSuspensionCompDamp = 1.5, fSuspensionReboundDamp = 2.3,
                 fRollCentreHeightFront = 0.35, fRollCentreHeightRear = 0.35, fAntiRollBarForce = 1.2 } },
    zentorno  = { label = 'Zentorno',      model = 'zentorno',  class = 'hyper',
        -- borulás ellen: alacsony súlypont, erős stabilizátor, magasabb dőlésközéppont (a tapadás a hyper alap)
        tune = { fInitialDriveForce = 0.52, topSpeedKmh = 295.0,
                 vecCentreOfMassOffset = { 0.0, 0.0, -0.45 }, fAntiRollBarForce = 2.2,
                 fRollCentreHeightFront = 0.5, fRollCentreHeightRear = 0.5,
                 fSuspensionForce = 3.2, fSuspensionCompDamp = 1.6, fSuspensionReboundDamp = 2.8,
                 fTractionCurveMax = 3.1, fTractionCurveMin = 2.9, fTractionCurveLateral = 23.0, fSteeringLock = 34.0,
                 fBrakeForce = 1.9 },
        stabilizer = true },   -- nagy sebességnél leszorítás + billenésgátló (client/stabilizer.lua)
    voltic2   = { label = 'Rocket Voltic', model = 'voltic2',   class = 'sport',
        tune = { fInitialDriveForce = 0.46, topSpeedKmh = 270.0, fDriveBiasFront = 0.0 } },
    vigilante = { label = 'Vigilante',     model = 'vigilante', class = 'sport',
        tune = { fMass = 2600.0, fInitialDriveForce = 0.47, topSpeedKmh = 280.0, fBrakeForce = 1.6 } },
    ruiner2   = { label = 'Ruiner 2000',   model = 'ruiner2',   class = 'muscle',
        tune = { topSpeedKmh = 265.0 } },
}

-- Stabilizátor (a stabilizer = true autóknál)
Config.StabDownforce = 0.028   -- extra gravitáció km/h-nként 60 km/h felett (9.8 az alap)
Config.StabMaxGravity = 14.5   -- ennél erősebben nem nyomja le
Config.StabRollDamp  = 0.5     -- a billenés hány %-át fogja vissza képkockánként (0-1)

Config.ContainerCooldown = 900   -- feltörés után ennyi mp-ig zárva marad a konténer mindenkinek (15 perc)
Config.ContainerProp     = 'prop_container_03a'
Config.ContainerBlips    = false   -- true = a konténerek látszanak a térképen

-- A konténerek: mindegyiknek 5 lehetséges helye van, és 2 óránként mindegyik egy másik helyre kerül.
--   car = melyik autó van benne;  locations = a lehetséges helyek
--   spawn (nem kötelező) = hova álljon ki az autó; ha nincs megadva, a legközelebbi útra kerül
Config.ContainerMoveInterval = 7200   -- mp (2 óra)
Config.Containers = {
    { car = 'rampbuggy', locations = {
        { x = 2875.0,  y = 1523.1,  z = 24.0,  heading = 74.6,  spawn = { x = 2853.4, y = 1523.6, z = 24.0, heading = 77.6 } },
        { x = 1730.0,  y = 3290.0,  z = 41.1,  heading = 15.0 },    -- Sandy Shores reptér, hangárok
        { x = 2675.1, y = 3514.2, z = 52.7, heading = 62.0, spawn = { x = 2666.6, y = 3521.5, z = 52.7, heading = 56.7 } }, -- YouTool környéke (saját)
        { x = 2950.0,  y = 2790.0,  z = 43.0,  heading = 300.0 },   -- Davis Quartz kőfejtő
        { x = 2125.0,  y = 4790.0,  z = 41.1,  heading = 115.0 },   -- McKenzie repülőtér
    } },
    { car = 'zentorno', locations = {
        { x = -972.0,  y = -1493.9, z = 5.0,   heading = 309.2, spawn = { x = -972.1, y = -1481.1, z = 5.0, heading = 16.6 } },
        { x = -455.0,  y = -1705.0, z = 18.8,  heading = 70.0 },    -- Rogers roncstelep
        { x = -120.0,  y = -2460.0, z = 6.0,   heading = 90.0 },    -- Elysian Island, dokkok
        { x = -1020.0, y = -2600.0, z = 13.9,  heading = 240.0 },   -- LSIA, raktárak
        { x = -1610.0, y = -1060.0, z = 13.0,  heading = 140.0 },   -- Del Perro móló, parkoló
    } },
    { car = 'voltic2', locations = {
        { x = 1145.5,  y = -2981.6, z = 5.9,   heading = 268.9, spawn = { x = 1167.6, y = -2973.6, z = 5.9, heading = 292.3 } },
        { x = -1270.0, y = -3380.0, z = 13.9,  heading = 330.0 },   -- LSIA, hangárok előtti beton
        { x = 880.0,   y = -3120.0, z = 5.9,   heading = 90.0 },    -- kikötő, nyugati rész
        { x = -210.2, y = -1957.4, z = 27.6, heading = 293.2, spawn = { x = -200.9, y = -1966.6, z = 27.6, heading = 208.2 } }, -- Maze Bank Aréna környéke (saját)
        { x = 520.0,   y = -620.0,  z = 24.8,  heading = 260.0 },   -- La Mesa, vasúti rendező
    } },
    { car = 'vigilante', locations = {
        { x = -1145.0, y = 802.0,   z = 167.4, heading = 323.1, spawn = { x = -1121.2, y = 789.4, z = 163.2, heading = 212.9 } },
        { x = -410.0,  y = 1180.0,  z = 325.6, heading = 165.0 },   -- Galileo obszervatórium, parkoló
        { x = -2293.1, y = 375.0, z = 174.6, heading = 25.6, spawn = { x = -2308.5, y = 380.7, z = 174.5, heading = 76.0 } }, -- Kortz Center (saját)
        { x = 2570.0,  y = 380.0,   z = 108.5, heading = 0.0 },     -- Tataviam kamionparkoló
        { x = -3150.0, y = 1095.0,  z = 20.7,  heading = 250.0 },   -- Chumash
    } },
    { car = 'ruiner2', locations = {
        { x = 1291.1,  y = 298.4,   z = 81.7,  heading = 149.8, spawn = { x = 1275.3, y = 292.2, z = 81.7, heading = 60.0 } },
        { x = -455.7, y = 6002.2, z = 31.3, heading = 104.8, spawn = { x = -476.9, y = 5993.5, z = 31.3, heading = 308.1 } }, -- Paleto Bay (saját)
        { x = 1700.0,  y = 4800.0,  z = 41.9,  heading = 90.0 },    -- Grapeseed
        { x = 1397.8, y = 3628.1, z = 34.9, heading = 106.4, spawn = { x = 1372.3, y = 3617.8, z = 34.9, heading = 203.1 } }, -- Sandy Shores, Liquor Ace (saját)
        { x = 433.8, y = 273.7, z = 103.2, heading = 245.5, spawn = { x = 438.5, y = 256.5, z = 103.2, heading = 180.7 } }, -- Vinewood (saját)
    } },
}

Config.CopCars = {
    -- Interceptor: nagyon stabil (alacsony súlypont, erős stabilizátor)
    { label = 'Interceptor',        model = 'police3', class = 'cop',
      tune = { vecCentreOfMassOffset = { 0.0, 0.0, -0.28 }, fAntiRollBarForce = 1.7,
               fRollCentreHeightFront = 0.42, fRollCentreHeightRear = 0.42, fSuspensionForce = 2.8,
               fTractionCurveMax = 2.88 } },
    -- Buffalo: élesebb kanyarodás, kevésbé borul
    { label = 'Buffalo (rendőr)',   model = 'police2', class = 'cop',
      tune = { vecCentreOfMassOffset = { 0.0, 0.0, -0.18 }, fAntiRollBarForce = 1.35,
               fRollCentreHeightFront = 0.34, fRollCentreHeightRear = 0.34,
               fSteeringLock = 45.0, fTractionCurveLateral = 20.0, fTractionCurveMax = 3.02 } },
    -- FIB Buffalo: kevésbé borul
    { label = 'FIB Buffalo',        model = 'fbi',     class = 'cop',
      tune = { vecCentreOfMassOffset = { 0.0, 0.0, -0.22 }, fAntiRollBarForce = 1.5,
               fRollCentreHeightFront = 0.38, fRollCentreHeightRear = 0.38 } },
    -- Crown Victoria (GTA: Police Cruiser): rendőr-handling, nehezebb, nagyon stabil
    { label = 'Crown Victoria',     model = 'police',  class = 'cop',
      tune = { fMass = 1850.0, fDriveBiasFront = 0.0, vecCentreOfMassOffset = { 0.0, 0.0, -0.3 },
               fAntiRollBarForce = 1.7, fRollCentreHeightFront = 0.42, fRollCentreHeightRear = 0.42,
               fSuspensionForce = 2.7, fTractionCurveMax = 2.88, topSpeedKmh = 250.0 } },
    -- Police Itali RSX (politalirsx): gyors interceptor szuperautó, de rendőr-stabil
    { label = 'Police Itali RSX',   model = 'politalirsx', sound = 'comet6', fallback = 'police2', class = 'cop',
      tune = { fMass = 1550.0, fDriveBiasFront = 0.3, fInitialDriveForce = 0.53, fInitialDriveMaxFlatVel = 190.0,
               fTractionCurveMax = 3.10, fTractionCurveMin = 2.85, fTractionCurveLateral = 21.5,
               fBrakeForce = 1.70, fLowSpeedTractionLossMult = 0.4, topSpeedKmh = 295.0 } },
    -- Police Dominator GTX (poldomgtx): izmos hátsókerék-hajtású rendőr muscle
    { label = 'Police Dominator GTX', model = 'poldomgtx', sound = 'dominator', fallback = 'police2', class = 'cop',
      tune = { fMass = 1750.0, fDriveBiasFront = 0.0, fInitialDriveForce = 0.48, fInitialDriveMaxFlatVel = 175.0,
               fTractionCurveMax = 2.90, fTractionCurveMin = 2.65, fHandBrakeForce = 0.8,
               fLowSpeedTractionLossMult = 0.7, topSpeedKmh = 275.0 } },
    -- 2015 Police Mustang GT (2015polstang): hátsókerék-hajtású rendőr muscle
    -- A többi zsaru autóval azonos handling (cop arcade lock, 250), csak stabilizáló beállítások
    { label = 'Police Mustang GT',  model = '2015polstang', sound = 'dominator', fallback = 'police2', class = 'cop',
      tune = { fDriveBiasFront = 0.0, vecCentreOfMassOffset = { 0.0, 0.0, -0.22 },
               fAntiRollBarForce = 1.4, fRollCentreHeightFront = 0.36, fRollCentreHeightRear = 0.36 } },
}

-- A rendőrök a versenyautók közül is választhatnak (a rendőrautók után, 4-től).
Config.CopsCanUseRacerCars = true
if Config.CopsCanUseRacerCars then
    for _, car in ipairs(Config.RacerCars) do Config.CopCars[#Config.CopCars + 1] = car end
end

-- Összefésüli a kategória handlingját az autó saját `tune` beállításaival,
-- majd ráhúzza a szerep szerinti ARCADE-kényszert (ez felülírja a tune magját:
-- tapadás, fék, gyorsulás, végsebesség) – így minden menekülő egyforma tempójú,
-- a zsaruk gyorsabbak de rosszabb kanyar/fék, a motor pedig motor-handlinget kap.
function Config.HandlingFor(car)
    local base = Config.Handling[car.class] or Config.Handling.sport
    local h = {}
    for k, v in pairs(base) do h[k] = v end
    if car.tune then for k, v in pairs(car.tune) do h[k] = v end end
    -- szerep: cop = zsaru, bike = motor, minden más = menekülő
    local lock = Config.Arcade.racer
    if car.op and Config.Arcade.op then lock = Config.Arcade.op
    elseif car.class == 'cop' then lock = Config.Arcade.cop
    elseif car.class == 'bike' then lock = Config.Arcade.bike end
    for k, v in pairs(lock) do h[k] = v end
    -- per-autó finomhangolás, ami MINDENT felülír (op autók egyedi beállítása)
    if car.opTune then for k, v in pairs(car.opTune) do h[k] = v end end
    return h
end

-- ═══════════════════════════════════════════════════════════════
--  KEZDŐHELYEK (a teljes térképen; a játék a legközelebbi útra igazítja)
-- ═══════════════════════════════════════════════════════════════
Config.Areas = {
    { name = 'Legion Square',          x = 215.0,   y = -860.0,  z = 30.0 },
    { name = 'Los Santos reptér',      x = -1030.0, y = -2730.0, z = 20.0 },
    { name = 'Vespucci Beach',         x = -1180.0, y = -1500.0, z = 4.0 },
    { name = 'Del Perro',              x = -1380.0, y = -560.0,  z = 30.0 },
    { name = 'Rockford Hills',         x = -800.0,  y = -100.0,  z = 37.0 },
    { name = 'Vinewood Boulevard',     x = 300.0,   y = 190.0,   z = 104.0 },
    { name = 'Mirror Park',            x = 1080.0,  y = -500.0,  z = 64.0 },
    { name = 'La Mesa',                x = 800.0,   y = -1000.0, z = 26.0 },
    { name = 'Kikötő',                 x = -100.0,  y = -2500.0, z = 6.0 },
    { name = 'Grove Street',           x = -100.0,  y = -1600.0, z = 31.0 },
    { name = 'Downtown Vinewood',      x = 640.0,   y = 0.0,     z = 82.0 },
    { name = 'Richman',                x = -1500.0, y = 50.0,    z = 54.0 },
    { name = 'Pacific Bluffs',         x = -2050.0, y = -380.0,  z = 11.0 },
    { name = 'Banham Canyon',          x = -3000.0, y = 300.0,   z = 15.0 },
    { name = 'Chumash',                x = -3150.0, y = 1100.0,  z = 20.0 },
    { name = 'Zancudo híd',            x = -2550.0, y = 2300.0,  z = 33.0 },
    { name = 'Harmony',                x = 560.0,   y = 2700.0,  z = 42.0 },
    { name = 'Route 68',               x = 1200.0,  y = 2650.0,  z = 38.0 },
    { name = 'Sandy Shores',           x = 1900.0,  y = 3700.0,  z = 32.0 },
    { name = 'Alamo-tó keleti part',   x = 2450.0,  y = 4100.0,  z = 38.0 },
    { name = 'Grapeseed',              x = 1700.0,  y = 4900.0,  z = 42.0 },
    { name = 'Paleto Bay',             x = -150.0,  y = 6350.0,  z = 31.0 },
    { name = 'Paleto erdő',            x = 1600.0,  y = 6400.0,  z = 25.0 },
    { name = 'Senora autópálya',       x = 2600.0,  y = 3000.0,  z = 44.0 },
    { name = 'Tataviam autópálya',     x = 2500.0,  y = -400.0,  z = 93.0 },
    { name = 'Vinewood Hills',         x = 0.0,     y = 650.0,   z = 205.0 },
}

-- ───────────── FFA aréna (Humane Labs) ─────────────
-- /ffa = belépés, /ffa kilep = kilépés, /ffa top = ranglista
-- Adminoknak: /ffapont = a helyed hozzáadása újraéledési pontként, /ffapontok = a saját pontok törlése
Config.FFA = {
    name          = 'Humane Labs',
    center        = { x = 3560.0, y = 3710.0, z = 30.0 },   -- a terület közepe
    radius        = 140.0,     -- ennél messzebb = kiment a területről
    leaveSeconds  = 5,         -- ennyi idő után rakja vissza, ha kint van
    roundSeconds  = 600,       -- egy kör hossza (10 perc)
    killGoal      = 25,        -- ennyi ölésnél véget ér a kör
    protectSeconds = 3,        -- újraéledés utáni védelem
    respawnDelay  = 2,         -- halál után ennyi mp múlva éledsz újra
    armor         = 100,
    -- alap újraéledési pontok (a magasságot a játék a talajhoz igazítja); a /ffapont-tal adottak ezek helyett lesznek
    spawns = {
        { x = 3530.0, y = 3660.0, z = 29.0 }, { x = 3565.0, y = 3725.0, z = 29.0 },
        { x = 3605.0, y = 3700.0, z = 29.0 }, { x = 3615.0, y = 3755.0, z = 29.0 },
        { x = 3500.0, y = 3735.0, z = 29.0 }, { x = 3585.0, y = 3645.0, z = 29.0 },
        { x = 3470.0, y = 3700.0, z = 29.0 }, { x = 3640.0, y = 3720.0, z = 29.0 },
        { x = 3525.0, y = 3775.0, z = 29.0 }, { x = 3590.0, y = 3785.0, z = 29.0 },
    },
    -- fegyvercsomagok (mindegyikhez jár egy pisztoly is)
    loadouts = {
        { id = 'pisztoly', label = 'Pisztoly',     desc = 'Gyors, pontos',          weapons = { 'WEAPON_PISTOL_MK2', 'WEAPON_HEAVYPISTOL' } },
        { id = 'smg',      label = 'SMG',          desc = 'Közelre, gyors tüzelés', weapons = { 'WEAPON_SMG' } },
        { id = 'puska',    label = 'Gépkarabély',  desc = 'Mindenre jó',            weapons = { 'WEAPON_CARBINERIFLE' } },
        { id = 'soretes',  label = 'Sörétes',      desc = 'Közelharc királya',      weapons = { 'WEAPON_PUMPSHOTGUN' } },
        { id = 'mester',   label = 'Mesterlövész', desc = 'Messzire, egy lövés',    weapons = { 'WEAPON_SNIPERRIFLE' } },
    },
    sidearm = 'WEAPON_PISTOL',
}

-- ───────────── RC Bandito verseny (mini autó, méretarányos ovál pálya) ─────────────
-- /rcverseny = belépés (időfutam), /rcverseny ki = kilépés, /rcverseny top = ranglista
-- Lapos területen, a pici RC Banditóhoz méretezett szűk pályán, körökre megy.
Config.RCRace = {
    model     = 'rcbandito',
    center    = { x = -1336.0, y = -3044.0, z = 13.95 },  -- a reptéri apron (lapos)
    radiusX   = 48.0,     -- az ovál pálya féltengelye X-ben
    radiusY   = 32.0,     -- és Y-ban (kicsi, a mini autóhoz)
    points    = 12,       -- hány kapu/checkpoint a körben
    laps      = 3,        -- hány kör a verseny
    cpRadius  = 4.5,      -- ekkora közelségre számít a checkpoint
    gateHalf  = 3.2,      -- a bója-kapuk fél szélessége
    countdown = 4,        -- indulás előtti visszaszámlálás (mp)
}


-- ═══════════════════════════════════════════════════════════════
--  ZSÁKMÁNY & INVENTORY (széfek feltörése → tárgy + pénz → OP autók)
--    - Széfeket törsz fel a térképen (ügyességi minijáték)
--    - Kapsz random TÁRGYAKAT + PÉNZT (minden szerver-oldalon mentve, license alapján)
--    - A tárgyakat eladod pénzért a boltban
--    - A pénzből OP-handlingű autókat veszel, amik a garázsodba kerülnek
-- ═══════════════════════════════════════════════════════════════

-- Tárgyak. value = eladási ár ($). use = (nem kötelező) speciális használat.
--   'easycrack' = a következő széf-feltörést könnyíti (nagyobb zöld mező, lassabb jelölő)
Config.Items = {
    telefon  = { label = 'Lopott telefon', emoji = '📱', value = 400 },
    ora      = { label = 'Luxusóra',       emoji = '⌚', value = 1200 },
    usb      = { label = 'Titkos USB',     emoji = '💽', value = 800 },
    arany    = { label = 'Aranyrúd',       emoji = '🪙', value = 2500 },
    festmeny = { label = 'Festmény',       emoji = '🖼', value = 3500 },
    gyemant  = { label = 'Gyémánt',        emoji = '💎', value = 5000 },
    lockpick = { label = 'Lockpick',       emoji = '🔓', value = 150, use = 'easycrack' },
}

-- Loot-beállítások (egy széf feltörésekor)
-- ───────────── FELTÖRÉSI SZINTEK (nehézség ↔ loot értéke összekötve) ─────────────
-- Minden loot-pontnak van egy `level`-je. A nehezebb szint:
--   - több lépés, keskenyebb zöld mező, gyorsabb jelölő  → NEHEZEBB feltörni
--   - cserébe több pénz + értékesebb tárgyak
-- Minijáték-paraméterek:
--   steps   = hány találat kell egymás után (bármelyik hiba → az egész bukik)
--   zoneW   = a zöld mező szélessége (kisebb = nehezebb)
--   speed   = a jelölő kezdősebessége (nagyobb = nehezebb)
--   speedUp = minden találat után ennyiszeresére gyorsul
--   shrink  = minden találat után a zöld mező ennyiszeresére szűkül
-- A Lockpick tárgy egy szintet "könnyít" (szélesebb mező + lassabb jelölő).
Config.CrackLevels = {
    -- KÖNNYŰ: értékláda – megoldható, de nem trivi; gyenge loot
    lada = {
        label = 'Értékláda',
        prop = 'prop_mil_crate_01', blipSprite = 478, blipColour = 47, cooldown = 300,
        -- lockpick minigame (feszítővas): picks = hány zárat kell kinyitni, tries = hány lockpick törhet el
        -- padding = sweet-spot szélesség (nagyobb = könnyebb), maxDist = érzékenység, pinDamage = törékenység (nagyobb = gyorsabban törik)
        picks = 1, tries = 4, padding = 9, maxDist = 55, pinDamage = 12, cylSpeed = 3,
        moneyMin = 150, moneyMax = 800, rolls = 1,
        table = {
            { item = 'telefon',  weight = 34 },
            { item = 'lockpick', weight = 22 },
            { item = 'ora',      weight = 12 },
            { item = 'usb',      weight = 9 },
            { item = nil,        weight = 33 },   -- semmi (csak pénz)
        },
    },
    -- NEHÉZ: széf – kemény feltörés (5 lépés, keskeny mező, gyors jelölő); értékes loot
    szef = {
        label = 'Széf',
        prop = 'p_v_43_safe_s', blipSprite = 500, blipColour = 5, cooldown = 900,
        -- NEHÉZ: 3 zárat kell kinyitni egymás után, keskeny sweet-spot, törékeny tűk
        picks = 3, tries = 3, padding = 4, maxDist = 40, pinDamage = 22, cylSpeed = 3.2,
        moneyMin = 2000, moneyMax = 6000, rolls = 3,
        table = {
            { item = 'ora',      weight = 20 },
            { item = 'usb',      weight = 16 },
            { item = 'arany',    weight = 20 },
            { item = 'festmeny', weight = 14 },
            { item = 'gyemant',  weight = 9 },
            { item = 'lockpick', weight = 9 },
            { item = nil,        weight = 12 },
        },
    },
}
Config.CrackLevelDefault = 'szef'   -- ha egy loot-pontnál nincs megadva level

-- Eltörhet-e a lockpick? false = SOHA nem törik, nyugodtan keresgélheted a nyitó pontot
-- (a lényeg a megfelelő szög megtalálása, nem a kopás). Ekkor a tries/pinDamage nem számít.
Config.LockpickCanBreak = false

-- Lockpick-könnyítés mértéke, ha a játékos elhasznál egy Lockpick tárgyat a feltörés előtt
Config.CrackEasyPadAdd     = 5     -- ennyivel szélesebb a sweet-spot (fok)
Config.CrackEasyTriesAdd   = 1     -- ennyivel több lockpick (ha egyáltalán törhet)
Config.CrackEasyDamageMult = 0.6   -- ennyiszer kevesebb tű-sérülés (lassabban törik)

Config.SafeMoveInterval = 5400   -- mp: a loot-pontok ennyi időnként új helyre kerülnek (1,5 óra)
Config.SafeBlips        = true    -- true = a loot-pontok látszanak a térképen

-- Loot-pontok. Minden ponthoz: level (lada/szef) + a lehetséges helyek.
-- A láda könnyű+gyenge, a széf nehéz+értékes. /koord paranccsal adhatsz új helyeket.
Config.Safes = {
    -- ── Értékládák (könnyebb) ──
    { level = 'lada', locations = {
        { x = 25.6,    y = -1347.4, z = 29.5,  heading = 270.0 },   -- 24/7 bolt, Strawberry
        { x = -47.5,   y = -1757.5, z = 29.4,  heading = 50.0 },    -- Grove Street bolt
        { x = 1163.0,  y = -323.0,  z = 69.2,  heading = 100.0 },   -- Mirror Park bolt
        { x = 1135.0,  y = -982.0,  z = 46.4,  heading = 275.0 },   -- Mission Row környéke
        { x = -707.5,  y = -914.3,  z = 19.2,  heading = 90.0 },    -- Little Seoul
    } },
    { level = 'lada', locations = {
        { x = 1728.0,  y = 6416.5,  z = 35.0,  heading = 240.0 },   -- Paleto bolt
        { x = 1961.5,  y = 3740.0,  z = 32.3,  heading = 300.0 },   -- Sandy Shores bolt
        { x = 548.0,   y = 2671.0,  z = 42.1,  heading = 95.0 },    -- Harmony bolt
        { x = -3042.0, y = 585.0,   z = 7.6,   heading = 15.0 },    -- Banham Canyon bolt
        { x = 253.0,   y = 225.0,   z = 101.7, heading = 160.0 },   -- Alta bolt
    } },
    -- ── Széfek (nehéz, értékes) ──
    { level = 'szef', locations = {
        { x = -1222.0, y = -908.0,  z = 12.3,  heading = 30.0 },    -- Del Perro
        { x = -2967.5, y = 390.0,   z = 15.0,  heading = 85.0 },    -- Great Ocean Hwy
        { x = -1393.0, y = -606.5,  z = 30.3,  heading = 30.0 },    -- Morningwood bank környéke
        { x = 2557.0,  y = 382.0,   z = 108.6, heading = 357.0 },   -- Tataviam
        { x = 373.0,   y = 326.0,   z = 103.6, heading = 255.0 },   -- Vinewood
    } },
    { level = 'szef', locations = {
        { x = -707.5,  y = -914.3,  z = 19.2,  heading = 270.0 },   -- Little Seoul tető
        { x = 1135.0,  y = -982.0,  z = 46.4,  heading = 95.0 },    -- Mission Row
        { x = 1163.0,  y = -323.0,  z = 69.2,  heading = 280.0 },   -- Mirror Park
        { x = -1037.0, y = -2737.0, z = 20.2,  heading = 330.0 },   -- LSIA
        { x = 2675.1,  y = 3514.2,  z = 52.7,  heading = 62.0 },    -- YouTool környéke
    } },
}

-- ───────────── BOLT: OP-handlingű autók pénzért ─────────────
-- A megvett autó bekerül a garázsba (mint a konténeres autók).
-- Ezek 'op = true' autók: brutál tapadás/gyorsulás/fék + magas végsebesség
-- (lásd Config.Arcade.op lentebb). A `class` csak a handling-alaphoz kell.
Config.ShopCars = {
    op_adder    = { label = 'Adder ⚡OP',      model = 'adder',    class = 'hyper', op = true, price = 35000, fallback = 'adder' },
    op_t20      = { label = 'T20 ⚡OP',        model = 't20',      class = 'hyper', op = true, price = 42000, fallback = 'adder' },
    op_nero2    = { label = 'Nero Custom ⚡OP', model = 'nero2',   class = 'hyper', op = true, price = 48000, fallback = 'adder' },
    op_vagner   = { label = 'Vagner ⚡OP',     model = 'vagner',   class = 'hyper', op = true, price = 52000, fallback = 'adder' },
    op_deveste  = { label = 'Deveste Eight ⚡OP', model = 'deveste', class = 'hyper', op = true, price = 60000, fallback = 'adder' },
    op_krieger  = { label = 'Krieger ⚡OP',    model = 'krieger',  class = 'hyper', op = true, price = 75000, fallback = 'adder' },
}

-- A bolti eladó (NPC). E gombbal (vagy /bolt paranccsal) nyílik.
Config.LootShop = { ped = 's_m_m_dockwork_01', x = -56.6, y = -1102.5, z = 26.4, heading = 148.8,
                    spawn = { x = -63.8, y = -1108.8, z = 26.3, heading = 58.2 } }   -- Premium Deluxe Motorsport előtt

-- ───────────── OP arcade-kényszer (a bolti autókhoz) ─────────────
-- A HandlingFor ezt húzza rá az 'op = true' autókra (felülírja a tapadást/féket/
-- gyorsulást/végsebességet). Itt hangolhatod, mennyire legyen "isten" az autó.
Config.Arcade.op = {
    -- hajtás / gyorsulás (brutál, de kezelhető)
    fInitialDriveForce = 1.0, fInitialDriveMaxFlatVel = 400.0, fDriveInertia = 1.0,
    fClutchChangeRateScaleUpShift = 8.0, fClutchChangeRateScaleDownShift = 8.0,
    fDriveBiasFront = 0.35,                       -- enyhe összkerék → kigyorsul, nem pörög el
    -- tapadás: nagyon erős, DE éles turn-in (NEM kamion). A 'lateral' a csúcstapadás
    -- csúszásszöge fokban: alacsony = azonnal fog, magas = kamionos/alulkormányzott.
    fTractionCurveMax = 4.6, fTractionCurveMin = 4.3, fTractionCurveLateral = 20.5,
    fLowSpeedTractionLossMult = 0.0, fTractionLossMult = 0.0, fTractionBiasFront = 0.49,
    -- STABILITÁS: alacsony súlypont + merev stabilizátor + magas dőlésközéppont → NEM borul
    vecCentreOfMassOffset = { 0.0, 0.0, -0.17 },
    fAntiRollBarForce = 1.6, fAntiRollBarBiasFront = 0.5,
    fRollCentreHeightFront = 0.5, fRollCentreHeightRear = 0.5,
    fSuspensionForce = 3.2, fSuspensionCompDamp = 1.6, fSuspensionReboundDamp = 2.4,
    -- kormányzás: nagyobb kormányszög → fürge, nem hajó
    fSteeringLock = 42.0,
    -- fék: erős, de nem bukfencel tőle
    fBrakeForce = 2.0, fBrakeBiasFront = 0.5, fHandBrakeForce = 0.7,
    topSpeedKmh = 345.0,
}

-- Per-autó felülírás (opTune) – csak amit külön kértél. Minden mást a közös op visz.
Config.ShopCars.op_deveste.opTune = {   -- gyorsabb + nagy sebességnél is fog
    topSpeedKmh = 360.0, fInitialDriveForce = 1.08,
    fTractionCurveMax = 4.9, fTractionCurveMin = 4.7, fTractionCurveLateral = 19.5,
}
Config.ShopCars.op_krieger.opTune = {   -- mint a deveste (nem borul, fog, gyorsabb)
    topSpeedKmh = 358.0, fInitialDriveForce = 1.08,
    fTractionCurveMax = 4.9, fTractionCurveMin = 4.7, fTractionCurveLateral = 19.5,
}
Config.ShopCars.op_nero2.opTune = {     -- gyorsabb végsebesség + gyorsulás + fék + nagy sebességű kanyar
    topSpeedKmh = 365.0, fInitialDriveForce = 1.12, fBrakeForce = 2.4,
    fTractionCurveMax = 4.9, fTractionCurveMin = 4.7, fTractionCurveLateral = 19.5,
}
Config.ShopCars.op_t20.opTune = {       -- mint a nero
    topSpeedKmh = 362.0, fInitialDriveForce = 1.10, fBrakeForce = 2.3,
    fTractionCurveMax = 4.9, fTractionCurveMin = 4.7, fTractionCurveLateral = 19.5,
}
Config.ShopCars.op_vagner.opTune = {    -- mint a nero + még élesebb kormány (semmi kamion)
    topSpeedKmh = 362.0, fInitialDriveForce = 1.10, fBrakeForce = 2.3,
    fTractionCurveMax = 4.9, fTractionCurveMin = 4.7, fTractionCurveLateral = 18.5,
    fSteeringLock = 44.0,
}
Config.ShopCars.op_adder.opTune = {     -- sokkal jobb handling, extra alacsony súlypont (ne boruljon)
    vecCentreOfMassOffset = { 0.0, 0.0, -0.24 },
    fTractionCurveLateral = 19.5, fSteeringLock = 43.0,
}


-- ═══════════════════════════════════════════════════════════════
--  FEGYVER-ARZENÁL (loot + Ammu-Nation bolt)
--    - Fegyver-stasheket törsz fel → konkrét fegyvert adnak (AP, UFO, sniper…)
--    - Ammu-Nationben pénzért alap fegyvereket + modokat/festést veszel
--    - A fegyverek szerverre mentve (owned), a szabad világban nálad vannak
--    - ÜLDÖZÉS/VERSENY közben a fegyverek letiltva (ott a menekülés a lényeg)
-- ═══════════════════════════════════════════════════════════════

Config.WeaponDisableInRound = true   -- true = üldözés/verseny közben nincs fegyver (FFA-ban van!)
Config.WeaponTints = {               -- festések (kinézet), amiket a boltban lehet venni
    { idx = 0, label = 'Alap',        price = 0 },
    { idx = 1, label = 'Zöld',        price = 500 },
    { idx = 2, label = 'Arany',       price = 3000 },
    { idx = 3, label = 'Rózsaszín',   price = 800 },
    { idx = 4, label = 'Army',        price = 500 },
    { idx = 5, label = 'LSPD',        price = 500 },
    { idx = 6, label = 'Narancs',     price = 500 },
    { idx = 7, label = 'Platina',     price = 5000 },
}

-- Minden fegyver. price = Ammu-ár ($); ha nincs price → csak loottal szerezhető.
-- mods = (nem kötelező) vehető kiegészítők { label, comp = komponens-név, price }.
-- ammo = alap lőszermennyiség (ennyit kapsz vétel/kézbevétel után).
-- ammoPrice = egy lőszercsomag ára ($); ha nincs, a motor automatikusan számol
--             egyet (lásd server/arsenal.lua). ammo<=1 (ütő/kés) → nincs lőszervétel.
Config.Weapons = {
    knife    = { label = 'Kés',           hash = 'WEAPON_KNIFE',        ammo = 1,    price = 500 },
    bat      = { label = 'Baseball ütő',  hash = 'WEAPON_BAT',          ammo = 1,    price = 300 },
    pistol   = { label = 'Pisztoly',      hash = 'WEAPON_PISTOL',       ammo = 250,  price = 2000, ammoPrice = 300,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_PI_SUPP_02',   price = 1500 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_PI_FLSH',      price = 800 },
            { label = 'Bővített tár',  comp = 'COMPONENT_PISTOL_CLIP_02',  price = 1200 },
        } },
    -- Egyedi SKINNES fegyverek (hp_weaponskins resource adja a kinézetet):
    pistolmk2 = { label = 'Pistol Mk2 (skin)', hash = 'WEAPON_PISTOL_MK2', ammo = 250, price = 5000, ammoPrice = 500,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_PI_SUPP_02',       price = 2000 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_PI_FLSH_02',       price = 900 },
            { label = 'Bővített tár',  comp = 'COMPONENT_PISTOL_MK2_CLIP_02',  price = 2200 },
        } },
    pistol50  = { label = 'Pistol .50 (skin)', hash = 'WEAPON_PISTOL50', ammo = 250, price = 4500, ammoPrice = 500,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_AR_SUPP_02',    price = 2000 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_PI_FLSH',       price = 900 },
            { label = 'Bővített tár',  comp = 'COMPONENT_PISTOL50_CLIP_02', price = 2000 },
        } },
    machinepistol = { label = 'Machine Pistol (Foxen skin)', hash = 'WEAPON_MACHINEPISTOL', ammo = 400, price = 5500, ammoPrice = 650,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_PI_SUPP',            price = 1800 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_PI_FLSH',            price = 900 },
            { label = 'Bővített tár',  comp = 'COMPONENT_MACHINEPISTOL_CLIP_02', price = 2200 },
        } },
    combat   = { label = 'Harci pisztoly', hash = 'WEAPON_COMBATPISTOL', ammo = 250, price = 3500, ammoPrice = 350,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_PI_SUPP',      price = 1500 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_PI_FLSH',      price = 800 },
            { label = 'Bővített tár',  comp = 'COMPONENT_COMBATPISTOL_CLIP_02', price = 1200 },
        } },
    microsmg = { label = 'Micro SMG',     hash = 'WEAPON_MICROSMG',     ammo = 400,  price = 6000, ammoPrice = 600,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_AR_SUPP_02',  price = 2000 },
            { label = 'Céltávcső',    comp = 'COMPONENT_AT_SCOPE_MACRO', price = 2500 },
            { label = 'Bővített tár',  comp = 'COMPONENT_MICROSMG_CLIP_02', price = 1800 },
        } },
    smg      = { label = 'SMG',           hash = 'WEAPON_SMG',          ammo = 400,  price = 9000, ammoPrice = 800,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_AR_SUPP_02',  price = 2000 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_AR_FLSH',     price = 800 },
            { label = 'Céltávcső',    comp = 'COMPONENT_AT_SCOPE_MACRO', price = 2500 },
            { label = 'Bővített tár',  comp = 'COMPONENT_SMG_CLIP_02',    price = 1800 },
        } },
    pump     = { label = 'Sörétes',       hash = 'WEAPON_PUMPSHOTGUN',  ammo = 120,  price = 7000, ammoPrice = 700,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_SR_SUPP',     price = 2000 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_AR_FLSH',     price = 800 },
        } },
    assault  = { label = 'Assault Rifle', hash = 'WEAPON_ASSAULTRIFLE', ammo = 450,  price = 14000, ammoPrice = 1000,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_AR_SUPP_02',  price = 3000 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_AR_FLSH',     price = 800 },
            { label = 'Céltávcső',    comp = 'COMPONENT_AT_SCOPE_MACRO', price = 3000 },
            { label = 'Markolat',     comp = 'COMPONENT_AT_AR_AFGRIP',   price = 1500 },
            { label = 'Bővített tár',  comp = 'COMPONENT_ASSAULTRIFLE_CLIP_02', price = 2500 },
        } },
    carbine  = { label = 'Gépkarabély',   hash = 'WEAPON_CARBINERIFLE', ammo = 450,  price = 18000, ammoPrice = 1200,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_AR_SUPP_02',  price = 3000 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_AR_FLSH',     price = 800 },
            { label = 'Céltávcső',    comp = 'COMPONENT_AT_SCOPE_MEDIUM',price = 3500 },
            { label = 'Markolat',     comp = 'COMPONENT_AT_AR_AFGRIP',   price = 1500 },
            { label = 'Bővített tár',  comp = 'COMPONENT_CARBINERIFLE_CLIP_02', price = 2500 },
        } },
    -- Csak loottal szerezhetők (nincs price) – de modot/lőszert itt is lehet venni rájuk:
    appistol = { label = 'AP Pistol',     hash = 'WEAPON_APPISTOL',     ammo = 250, ammoPrice = 400,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_PI_SUPP',      price = 1500 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_PI_FLSH',      price = 800 },
            { label = 'Bővített tár',  comp = 'COMPONENT_APPISTOL_CLIP_02', price = 1200 },
        } },
    marksman = { label = 'Marksman Rifle', hash = 'WEAPON_MARKSMANRIFLE', ammo = 120, ammoPrice = 900,
        mods = {
            { label = 'Hangtompító',  comp = 'COMPONENT_AT_AR_SUPP',      price = 3000 },
            { label = 'Zseblámpa',    comp = 'COMPONENT_AT_AR_FLSH',     price = 800 },
            { label = 'Markolat',     comp = 'COMPONENT_AT_AR_AFGRIP',   price = 1500 },
            { label = 'Bővített tár',  comp = 'COMPONENT_MARKSMANRIFLE_CLIP_02', price = 2500 },
        } },
    heavy    = { label = 'Heavy Sniper',  hash = 'WEAPON_HEAVYSNIPER',   ammo = 50, ammoPrice = 1500 },
    heavymk2 = { label = 'Heavy Sniper .50 (Mk2)', hash = 'WEAPON_HEAVYSNIPER_MK2', ammo = 50, ammoPrice = 1800,
        mods = {
            { label = 'Céltávcső+',   comp = 'COMPONENT_AT_SCOPE_MAX',   price = 4000 },
            { label = 'Bővített tár',  comp = 'COMPONENT_HEAVYSNIPER_MK2_CLIP_02', price = 3500 },
        } },
    raypistol = { label = 'Up-n-Atomizer (UFO)', hash = 'WEAPON_RAYPISTOL', ammo = 9999 },
}

-- Ammu-Nation boltok (eladó NPC + E / a bolt /ammu paranccsal is nyílik)
Config.GunShopPed = 'mp_m_shopkeep_01'
Config.GunShops = {
    { name = 'Ammu-Nation – Little Seoul', x = 21.7,    y = -1107.3, z = 29.8,  heading = 160.0 },
    { name = 'Ammu-Nation – Hawick',       x = 844.3,   y = -1033.4, z = 28.2,  heading = 0.0 },
    { name = 'Ammu-Nation – Sandy Shores', x = 1692.4,  y = 3759.5,  z = 34.7,  heading = 230.0 },
    { name = 'Ammu-Nation – Paleto Bay',   x = -330.6,  y = 6083.3,  z = 31.5,  heading = 225.0 },
}

-- Feltörhető fegyver-stashek. Minden stash EGY konkrét fegyvert ad.
--   weapon = a Config.Weapons kulcsa;  level = feltörési nehézség (lada/szef);  loc = hol van
--   A stashek FIXEK (nem mozognak). /koord-dal adhatsz pontosabb/belső helyet.
Config.CrackLevels.fegyver = {
    label = 'Fegyverláda',
    prop = 'prop_box_ammo04a', blipSprite = 110, blipColour = 1, cooldown = 1200,
    -- KÖZEPES-NEHÉZ: 2 zár, mérsékelt sweet-spot
    picks = 2, tries = 3, padding = 5, maxDist = 45, pinDamage = 20, cylSpeed = 3,
}
Config.WeaponStashes = {
    -- Humane Labs környéke → AP Pistol (több hely). Ha belső pontot akarsz: /koord → átteszem.
    { weapon = 'appistol', level = 'fegyver', loc = { x = 3537.0, y = 3675.0, z = 28.1,  heading = 160.0 } },
    { weapon = 'appistol', level = 'fegyver', loc = { x = 3618.0, y = 3741.0, z = 28.1,  heading = 300.0 } },
    { weapon = 'appistol', level = 'fegyver', loc = { x = 3488.0, y = 3717.0, z = 28.1,  heading = 90.0 } },
    -- Kortz Center → Up-n-Atomizer (UFO-s pisztoly), eldugva
    { weapon = 'raypistol', level = 'szef',  loc = { x = -2243.0, y = 264.0,  z = 174.6, heading = 290.0 } },
    -- Sniperek magaslati/eldugott helyeken
    { weapon = 'heavy',    level = 'szef',   loc = { x = 501.0,   y = 5604.0, z = 797.9, heading = 200.0 } },  -- Chiliad csúcs
    { weapon = 'heavymk2', level = 'fegyver', loc = { x = -1330.0, y = -3044.0, z = 13.9, heading = 330.0 } }, -- reptéri hangár
    { weapon = 'marksman', level = 'szef',   loc = { x = 2490.0,  y = 2606.0, z = 38.0,  heading = 10.0 } },   -- börtön környéke
}
-- Fegyver-stashek hozzáfűzése a loot-pontokhoz (fix, egy hely, konkrét fegyver)
for _, ws in ipairs(Config.WeaponStashes) do
    Config.Safes[#Config.Safes + 1] = {
        level = ws.level or 'fegyver', weapon = ws.weapon, fixed = true,
        locations = { ws.loc },
    }
end

-- =====================================================================
--  BANKRABLÁS (heist) – NPC-k őrzik, likvidálni kell őket, aztán törni
-- =====================================================================
--  Hogyan működik:
--   • A bank terminálnál E → indul a rablás (ha a hírneved elég + nincs cooldownon).
--   • Megjelennek az ŐRÖK (guards). Amíg élnek, a páncélterem NEM törhető.
--   • Közben RIADÓ: X perc múlva lejár, és jönnek a zsaru NPC hullámok (cops).
--   • A széfeket/páncéltermet a megszokott lockpick minijátékkal töröd fel.
--   • Minden feltört egység egy RÉSZESEDÉST tesz a "függő" zsákmányodhoz.
--   • A pénzt CSAK akkor kapod meg, ha élve kijutsz a MENEKÜLŐ ZÓNÁba!
--     Ha meghalsz / elkapnak / lejár a riadó → a függő zsákmány ELVÉSZ.
--   • A bank kasszája IDŐVEL FELTÖLTŐDIK: minél régebben rabolták, annál több.
--     Rablás után a bank cooldownra megy MINDENKINEK, és a kassza nullázódik.
--   • Hírnév (rep) nyitja a nagyobb bankokat; ranglista a legnagyobb melóról.
--   • Csapat-bónusz: ahány másik játékos a menekülő zónában van veled, annyiszor
--     +teamBonus a kifizetés (vidd a haverokat, segítsenek az őrökkel/zsarukkal!).
Config.Heist = {
    enabled     = true,
    teamBonus   = 0.15,   -- +15% / közeli társ a menekülésnél (max 4 társ számít)
    teamMax     = 4,
    escapeRadius = 30.0,  -- ekkora körben kell lenned a menekülőponttól a kifizetéshez
    guardAlertDist = 8.0, -- ennyire közelednek az őrök a kezdőponthoz spawnkor

    -- Akik ace-jog NÉLKÜL is használhatják a /rablasreset parancsot (teszt).
    -- Ide a SAJÁT licenszedet írd (license: előtag nélkül vagy azzal is jó).
    -- A sima licenszed megjeleníti a /mylicense parancs, vagy a /rablasreset,
    -- ha nincs jogod. Üres lista = csak ace-admin használhatja.
    adminLicenses = {
        -- 'ide_jon_a_licensz_karaktersorod',
    },

    banks = {
        ----------------------------------------------------------------
        -- 1. TIER – Fleeca (Legion Square). Kezdő meló, hírnév 0.
        ----------------------------------------------------------------
        {
            key = 'fleeca_legion', label = 'Fleeca Bank – Legion Sq.', tier = 1,
            repReq = 0,
            blip = { sprite = 108, colour = 2, scale = 0.9 },
            -- INDÍTÓ PONT (ide állsz E-vel). /koord-dal pontosíthatod.
            terminal = { x = 150.26, y = -1040.20, z = 29.37, heading = 160.0 },
            -- ŐRÖK: a bank belsejét védik. count db, a center körül radius sugárban.
            guards = {
                model = 's_m_m_security_01', weapon = 'WEAPON_PISTOL', count = 2,
                accuracy = 25, health = 150,
                center = { x = 149.0, y = -1046.5, z = 29.37 }, radius = 4.0,
            },
            -- SZÉFEK (deposit): count db, a center körül körben kirakva.
            deposits = {
                count = 3, center = { x = 146.5, y = -1046.8, z = 29.37 }, radius = 2.2,
                crack = { picks = 1, tries = 4, padding = 8, maxDist = 52, pinDamage = 13, cylSpeed = 2.5, label = 'Széf' },
            },
            -- PÁNCÉLTEREM (vault): 1 db, nehezebb törés, nagyobb részesedés.
            vault = {
                x = 147.1, y = -1049.6, z = 29.37, heading = 70.0,
                crack = { picks = 2, tries = 3, padding = 5, maxDist = 44, pinDamage = 19, cylSpeed = 3.2, label = 'Páncélterem' },
            },
            -- MENEKÜLŐ PONT: ide érj vissza élve (autóval is).
            escape = { x = 124.0, y = -1090.0, z = 29.0 },
            -- KASSZA: base = minimum, óránként accrualPerHour-ral nő, max-ig.
            cash = { base = 1500, accrualPerHour = 1000, max = 4000, vaultShare = 0.45 },
            alarmSec = 240, cooldownSec = 2700, repReward = 4,
            -- ZSARU HULLÁMOK a riadó után (NPC nyomás). waves db, egyenként perWave.
            cops = { model = 's_m_y_cop_01', weapon = 'WEAPON_PISTOL', waves = 2, perWave = 2, accuracy = 20, firstWaveSec = 60, waveGapSec = 70 },
        },

        ----------------------------------------------------------------
        -- 2. TIER – Fleeca (Hawick Ave). Közepes, hírnév 5.
        ----------------------------------------------------------------
        {
            key = 'fleeca_hawick', label = 'Fleeca Bank – Hawick', tier = 2,
            repReq = 5,
            blip = { sprite = 108, colour = 5, scale = 0.9 },
            terminal = { x = -351.5, y = -49.6, z = 49.04, heading = 70.0 },
            guards = {
                model = 's_m_m_security_01', weapon = 'WEAPON_COMBATPISTOL', count = 3,
                accuracy = 35, health = 200,
                center = { x = -353.5, y = -53.0, z = 49.04 }, radius = 4.5,
            },
            deposits = {
                count = 4, center = { x = -356.0, y = -53.5, z = 49.04 }, radius = 2.4,
                crack = { picks = 2, tries = 3, padding = 7, maxDist = 50, pinDamage = 16, cylSpeed = 2.9, label = 'Széf' },
            },
            vault = {
                x = -356.8, y = -56.5, z = 49.04, heading = 250.0,
                crack = { picks = 3, tries = 3, padding = 5, maxDist = 42, pinDamage = 22, cylSpeed = 3.6, label = 'Páncélterem' },
            },
            escape = { x = -330.0, y = -95.0, z = 48.5 },
            cash = { base = 4500, accrualPerHour = 2500, max = 11000, vaultShare = 0.5 },
            alarmSec = 300, cooldownSec = 4500, repReward = 7,
            cops = { model = 's_m_y_cop_01', weapon = 'WEAPON_COMBATPISTOL', waves = 3, perWave = 2, accuracy = 30, firstWaveSec = 55, waveGapSec = 60 },
        },

        ----------------------------------------------------------------
        -- 3. TIER – ÁLLAMI NAGYBANK (Pacific Standard). Hírnév 15.
        --   Ez a nagy meló: sok őr, erős zsaru nyomás, 15–30k kassza.
        ----------------------------------------------------------------
        {
            key = 'pacific_standard', label = 'Állami Nagybank – Pacific Std.', tier = 3,
            repReq = 15,
            blip = { sprite = 108, colour = 1, scale = 1.0 },
            terminal = { x = 235.0, y = 216.0, z = 106.29, heading = 340.0 },
            guards = {
                model = 's_m_m_armoured_01', weapon = 'WEAPON_CARBINERIFLE', count = 5,
                accuracy = 45, health = 320, armour = 100,
                center = { x = 253.0, y = 223.5, z = 101.68 }, radius = 7.0,
            },
            deposits = {
                count = 5, center = { x = 254.5, y = 225.0, z = 101.68 }, radius = 3.2,
                crack = { picks = 3, tries = 3, padding = 6, maxDist = 46, pinDamage = 20, cylSpeed = 3.4, label = 'Betétfiók' },
            },
            vault = {
                x = 257.0, y = 220.5, z = 101.68, heading = 160.0,
                crack = { picks = 4, tries = 2, padding = 4, maxDist = 40, pinDamage = 25, cylSpeed = 4.0, label = 'Fő páncélterem' },
            },
            escape = { x = 213.0, y = 180.0, z = 104.5 },
            cash = { base = 12000, accrualPerHour = 6000, max = 30000, vaultShare = 0.5 },
            alarmSec = 420, cooldownSec = 7200, repReward = 12,
            cops = { model = 's_m_y_swat_01', weapon = 'WEAPON_CARBINERIFLE', waves = 4, perWave = 3, accuracy = 40, health = 220, firstWaveSec = 50, waveGapSec = 55 },
        },

        ----------------------------------------------------------------
        -- 4. TIER – PALETO BAY (Blaine County Savings). A LEGDURVÁBB BANK.
        --   Vidéki nagymeló: páncélos őrök karabéllyal, kemény NOOSE/SWAT
        --   hullámok, 25–60k kassza. Hírnév 30 (Mester).
        ----------------------------------------------------------------
        {
            key = 'paleto_savings', label = 'Paleto Bay – Blaine Co. Savings', tier = 4,
            repReq = 30,
            blip = { sprite = 108, colour = 1, scale = 1.0 },
            -- Paleto Bay bank bejárata (a főút mellett). /koord-dal finomíthatod.
            terminal = { x = -104.8, y = 6463.5, z = 31.63, heading = 45.0 },
            guards = {
                model = 's_m_m_armoured_01', weapon = 'WEAPON_CARBINERIFLE', count = 7,
                accuracy = 55, health = 400, armour = 150,
                center = { x = -109.0, y = 6466.5, z = 31.63 }, radius = 5.0,
            },
            deposits = {
                count = 5, center = { x = -111.0, y = 6468.5, z = 31.63 }, radius = 3.0,
                crack = { picks = 4, tries = 3, padding = 5, maxDist = 42, pinDamage = 23, cylSpeed = 3.8, label = 'Betétfiók' },
            },
            vault = {
                x = -112.5, y = 6465.5, z = 31.63, heading = 250.0,
                crack = { picks = 5, tries = 2, padding = 3, maxDist = 38, pinDamage = 28, cylSpeed = 4.5, label = 'Fő páncélterem' },
            },
            escape = { x = -146.0, y = 6366.0, z = 30.5 },
            cash = { base = 25000, accrualPerHour = 10000, max = 60000, vaultShare = 0.55 },
            alarmSec = 480, cooldownSec = 10800, repReward = 18,
            cops = { model = 's_m_y_swat_01', weapon = 'WEAPON_CARBINERIFLE', waves = 5, perWave = 3, accuracy = 48, health = 260, armour = 100, firstWaveSec = 45, waveGapSec = 50 },
        },

        ----------------------------------------------------------------
        -- 5. TIER – HUMANE LABS & RESEARCH. A LEGKEMÉNYEBB MELÓ.
        --   Katonai kutatólabor: tengerészgyalogos őrök, folyamatos
        --   hadsereg-hullámok, 40–100k zsákmány. Hírnév 60 (Legenda).
        --   Ide csak csapattal érdemes menni.
        ----------------------------------------------------------------
        {
            key = 'humane_labs', label = 'Humane Labs – Kutatólabor', tier = 5,
            repReq = 60,
            blip = { sprite = 108, colour = 6, scale = 1.1 },
            -- Humane Labs komplexum (Blaine County). Pontos /koord-ok beállítva.
            terminal = { x = 3625.0, y = 3750.5, z = 28.5, heading = 43.7 },
            guards = {
                model = 's_m_y_marine_01', weapon = 'WEAPON_SPECIALCARBINE', count = 8,
                accuracy = 62, health = 500, armour = 200,
                center = { x = 3612.0, y = 3733.0, z = 28.7 }, radius = 8.0,
            },
            deposits = {
                -- Explicit koordináták (ha vannak points, a count/center/radius nem számít).
                points = {
                    { x = 3598.7, y = 3704.6, z = 29.7 },
                    { x = 3598.9, y = 3717.9, z = 29.7 },
                    { x = 3591.8, y = 3720.8, z = 29.7 },
                    { x = 3596.6, y = 3714.4, z = 29.7 },
                    { x = 3591.2, y = 3710.9, z = 29.7 },
                },
                crack = { picks = 4, tries = 2, padding = 4, maxDist = 38, pinDamage = 26, cylSpeed = 4.2, label = 'Biztonsági láda' },
            },
            vault = {
                x = 3602.0, y = 3728.2, z = 29.7, heading = 97.2,
                crack = { picks = 6, tries = 1, padding = 3, maxDist = 34, pinDamage = 32, cylSpeed = 5.0, label = 'Fő adatszéf' },
            },
            escape = { x = 3681.0, y = 3775.0, z = 28.6 },
            cash = { base = 40000, accrualPerHour = 15000, max = 100000, vaultShare = 0.6 },
            alarmSec = 600, cooldownSec = 14400, repReward = 25,
            cops = { model = 's_m_y_marine_03', weapon = 'WEAPON_CARBINERIFLE', waves = 6, perWave = 4, accuracy = 55, health = 300, armour = 100, firstWaveSec = 40, waveGapSec = 45 },
        },
    },

    -- Hírnév-szintek (csak kijelzéshez / üzenethez). A repReq a bankoknál dönt.
    repTiers = {
        { rep = 0,  name = 'Újonc' },
        { rep = 5,  name = 'Betörő' },
        { rep = 15, name = 'Profi' },
        { rep = 30, name = 'Mester' },
        { rep = 60, name = 'Legenda' },
    },
}
