-- FOB Lojistik - Client HUD (dış bağımlılık yok)
if not CLIENT then return end

surface.CreateFont("fob_hud_med",    { font="Roboto", size=17, weight=600, antialias=true })
surface.CreateFont("fob_hud_small",  { font="Roboto", size=14, weight=400, antialias=true })
surface.CreateFont("fob_hud_tiny",   { font="Roboto", size=12, weight=400, antialias=true })
surface.CreateFont("fob_alert_font", { font="Roboto", size=32, weight=800, antialias=true })
surface.CreateFont("fob_notify_font",{ font="Roboto", size=15, weight=600, antialias=true })

local HUD_X, HUD_Y = 10, 80
local HUD_W, HUD_H = 230, 148
local HUD_A = 0

local matCache = {}
local function getMat(path)
    if not matCache[path] then matCache[path] = Material(path, "smooth") end
    return matCache[path]
end

local function drawBar(x, y, w, h, frac, col)
    draw.RoundedBox(3, x, y, w, h, Color(20,20,20,180))
    if frac > 0 then
        draw.RoundedBox(3, x+2, y+2, math.max(1, (w-4)*frac), h-4, col)
    end
end

hook.Add("HUDPaint", "fob_hud_main", function()
    local ply    = LocalPlayer()
    local myTeam = ply:GetFobTeam()
    if not myTeam then return end

    HUD_A = Lerp(4 * FrameTime(), HUD_A, 1)
    surface.SetAlphaMultiplier(HUD_A)

    local td  = FOB_TEAMS[myTeam]
    local res = FOB_SYSTEM.teamResources[myTeam] or {}

    -- Panel arka planı
    draw.RoundedBox(8, HUD_X, HUD_Y, HUD_W, HUD_H, Color(12,15,25,215))
    draw.RoundedBox(8, HUD_X+1, HUD_Y+1, HUD_W-2, HUD_H-2, Color(22,28,45,205))

    -- Üst renk çizgisi
    surface.SetDrawColor(td.color.r, td.color.g, td.color.b, 200)
    surface.DrawRect(HUD_X+8, HUD_Y+8, HUD_W-16, 2)

    draw.SimpleText(td.name .. " Kaynakları", "fob_hud_small",
        HUD_X+12, HUD_Y+14, Color(220,220,220))

    local rowY = HUD_Y + 34
    for _, rk in ipairs(FOB_RESOURCE_ORDER) do
        local rd  = FOB_RESOURCES[rk]
        local amt = res[rk] or 0
        local col = rd.color
        local frac= math.Clamp(amt / rd.maxStack, 0, 1)

        -- İkon
        local mat = getMat(rd.icon)
        if mat then
            surface.SetMaterial(mat)
            surface.SetDrawColor(col.r, col.g, col.b, 220)
            surface.DrawTexturedRect(HUD_X+10, rowY, 13, 13)
        end

        drawBar(HUD_X+27, rowY+2, HUD_W-72, 9, frac, col)
        draw.SimpleText(FOB_SYSTEM.formatNum(amt), "fob_hud_tiny",
            HUD_X+HUD_W-40, rowY, Color(200,200,200))
        rowY = rowY + 20
    end

    -- Taşınan kaynaklar
    local carry   = FOB_SYSTEM.playerCarry or {}
    local hasCarry= false
    for _, v in pairs(carry) do if (v or 0) > 0 then hasCarry = true break end end

    if hasCarry then
        local cy  = HUD_Y + HUD_H + 6
        local lines= 0
        for _, rk in ipairs(FOB_RESOURCE_ORDER) do if (carry[rk] or 0) > 0 then lines=lines+1 end end
        local ch  = 20 + lines * 16
        draw.RoundedBox(6, HUD_X, cy, HUD_W, ch, Color(18,24,42,210))
        draw.SimpleText("Taşıyorsunuz", "fob_hud_tiny", HUD_X+10, cy+5, Color(180,180,180))
        local ry = cy + 18
        for _, rk in ipairs(FOB_RESOURCE_ORDER) do
            local a = carry[rk] or 0
            if a > 0 then
                local rd  = FOB_RESOURCES[rk]
                draw.SimpleText(rd.displayName .. ": " .. FOB_SYSTEM.formatNum(a),
                    "fob_hud_tiny", HUD_X+10, ry, rd.color)
                ry = ry + 15
            end
        end
    end

    surface.SetAlphaMultiplier(1)

    FOB_SYSTEM.drawNotifications()
    FOB_SYSTEM.drawCaptureAlert()
end)

-- ============================================================
-- BİLDİRİMLER
-- ============================================================
function FOB_SYSTEM.drawNotifications()
    local scrW, scrH = ScrW(), ScrH()
    local nW, nH     = 320, 34
    local now        = CurTime()

    for i = #FOB_SYSTEM.notifications, 1, -1 do
        local n   = FOB_SYSTEM.notifications[i]
        local age = now - n.born
        if age > n.life then
            table.remove(FOB_SYSTEM.notifications, i)
        else
            local fadeIn  = math.Clamp(age / 0.15, 0, 1)
            local fadeOut = 1 - math.Clamp((age - (n.life - 0.5)) / 0.5, 0, 1)
            local alpha   = fadeIn * fadeOut
            local x = scrW - nW - 10
            local y = scrH - 60 - (i-1) * (nH + 4)

            surface.SetAlphaMultiplier(alpha)
            draw.RoundedBox(6, x, y, nW, nH, Color(10,13,22,225))
            draw.RoundedBox(6, x+1, y+1, nW-2, nH-2, Color(25,30,50,215))
            surface.SetDrawColor(n.color.r, n.color.g, n.color.b, 255)
            surface.DrawRect(x+6, y+6, 3, nH-12)
            draw.SimpleText(n.msg, "fob_notify_font",
                x+16, y+nH/2, Color(220,220,220), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            surface.SetAlphaMultiplier(1)
        end
    end
end

-- ============================================================
-- ELE GEÇİRME UYARISI
-- ============================================================
function FOB_SYSTEM.drawCaptureAlert()
    local alert = FOB_SYSTEM.captureAlert
    if not alert then return end

    local age = CurTime() - alert.born
    if age > alert.life then FOB_SYSTEM.captureAlert = nil return end

    local fadeIn  = math.Clamp(age / 0.3, 0, 1)
    local fadeOut = 1 - math.Clamp((age - (alert.life - 0.8)) / 0.8, 0, 1)
    local alpha   = fadeIn * fadeOut
    local col     = alert.color
    local scrW, scrH = ScrW(), ScrH()

    surface.SetAlphaMultiplier(alpha)
    surface.SetDrawColor(col.r, col.g, col.b, 160)
    surface.DrawRect(0, scrH/2 - 30, scrW, 60)
    surface.SetDrawColor(0, 0, 0, 100)
    surface.DrawRect(0, scrH/2 - 30, scrW, 60)
    draw.SimpleText(alert.msg, "fob_alert_font",
        scrW/2, scrH/2, Color(255,255,255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    surface.SetAlphaMultiplier(1)
end

-- ============================================================
-- B TUŞU - LOJİSTİK PANEL
-- ============================================================
local logCooldown = 0
hook.Add("Think", "fob_logistics_hotkey", function()
    local ply = LocalPlayer()
    if not ply:GetFobTeam() then return end
    if IsValid(vgui.GetKeyboardFocus()) or gui.IsConsoleVisible() then return end

    if input.IsKeyDown(KEY_B) and CurTime() > logCooldown then
        logCooldown = CurTime() + 0.5
        FOB_SYSTEM.openLogisticsPanel()
    end
end)
