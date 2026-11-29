-- Egyszerű képernyőre rajzoló segédfüggvények

-- A GTA betűtípusai nem ismerik az ő/ű betűt, ezért ö/ü-re cseréljük.
function HuFix(s)
    return (s:gsub('ő', 'ö'):gsub('Ő', 'Ö'):gsub('ű', 'ü'):gsub('Ű', 'Ü'))
end

function DrawTxt(x, y, scale, text, r, g, b, a, center, font)
    SetTextFont(font or 4)
    SetTextScale(scale, scale)
    SetTextColour(r or 255, g or 255, b or 255, a or 255)
    SetTextOutline()
    SetTextDropShadow()
    if center then SetTextCentre(true) end
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(HuFix(text))
    EndTextCommandDisplayText(x, y)
end

function DrawBar(x, y, w, h, progress, r, g, b)
    progress = math.max(0.0, math.min(1.0, progress))
    DrawRect(x, y, w, h, 0, 0, 0, 160)
    if progress > 0 then
        DrawRect(x - w / 2 + (w * progress) / 2, y, w * progress, h, r, g, b, 230)
    end
end

function Notify(text)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(HuFix(text))
    EndTextCommandThefeedPostTicker(false, true)
end

function FormatTime(ms)
    if ms < 0 then ms = 0 end
    local s = math.floor(ms / 1000)
    return ('%d:%02d'):format(math.floor(s / 60), s % 60)
end
