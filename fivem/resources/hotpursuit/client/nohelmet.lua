-- Motoros sisak teljes letiltása.
-- Senki karaktere ne vegyen fel sisakot, amikor motorra száll.
-- (Kliens-oldali, így minden játékosnál működik.)

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        -- 35-ös config flag = ne szereljen fel automatikusan sisakot motoron
        SetPedConfigFlag(ped, 35, false)
        -- egyáltalán ne viselhessen sisakot
        SetPedHelmet(ped, false)
        -- biztonsági háló: ha valahogy mégis felkerült, vedd le
        if IsPedWearingHelmet(ped) then
            RemovePedHelmet(ped, true)
        end
        Wait(1000)
    end
end)
