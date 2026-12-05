-- Motoros sisak TELJES letiltása (önálló resource).
-- Senki karaktere ne vegyen fel sisakot, amikor motorra száll.
-- Kliens-oldali, így minden játékosnál működik. Nincs függősége.
--
-- Bekapcsolás a server.cfg-ben:   ensure nohelmet

CreateThread(function()
    while true do
        local ped = PlayerPedId()

        -- soha ne viselhessen sisakot, és a játék se tegye fel automatikusan
        SetPedHelmet(ped, false)
        SetPedConfigFlag(ped, 35, false)   -- ne kényszerítse a sisakot motoron

        -- ha mégis felkerült, azonnal le: sisak + sisak-prop (0-s prop slot)
        if IsPedWearingHelmet(ped) then
            RemovePedHelmet(ped, true)
            ClearPedProp(ped, 0)
        end

        -- motoron / motorra szállás közben MINDEN képkockában figyelünk,
        -- hogy a sisak fel se villanjon; egyébként ritkán (nem terheli a gépet)
        local entering = GetVehiclePedIsEntering(ped)
        local fast = IsPedOnAnyBike(ped)
            or (entering ~= 0 and IsThisModelABike(GetEntityModel(entering)))
        if fast then Wait(0) else Wait(300) end
    end
end)
