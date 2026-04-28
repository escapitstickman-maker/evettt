-- FOB Ana Panel
-- DPanel kullanılıyor (DFrame yerine) - başlık barı event yakalama sorunu yok
if not CLIENT then return end

surface.CreateFont("fob_pt",  { font="Roboto", size=20, weight=700, antialias=true })
surface.CreateFont("fob_pl",  { font="Roboto", size=15, weight=500, antialias=true })
surface.CreateFont("fob_ps",  { font="Roboto", size=13, weight=400, antialias=true })
surface.CreateFont("fob_pb",  { font="Roboto", size=14, weight=700, antialias=true })

local C = {
    bg    = Color(14,18,30,248),
    bgL   = Color(22,28,48,242),
    hdr   = Color(28,36,60,255),
    btn   = Color(33,43,72,255),
    btnH  = Color(48,62,105,255),
    green = Color(33,105,52,255),
    red   = Color(115,33,33,255),
    blue  = Color(33,68,135,255),
    txt   = Color(220,225,235),
    dim   = Color(135,145,165),
    gold  = Color(230,185,50),
    line  = Color(42,52,82),
}

-- ── Miktar giriş popup ──────────────────────────────────────
function FOB_SYSTEM.askAmount(title, callback)
    local fr = vgui.Create("DFrame")
    fr:SetTitle(title)
    fr:SetSize(280, 110)
    fr:Center()
    fr:MakePopup()

    local ent = vgui.Create("DTextEntry", fr)
    ent:SetPos(10, 34)
    ent:SetSize(260, 30)
    ent:SetNumeric(true)
    ent:SetPlaceholderText("Miktar giriniz...")
    function ent:OnEnter()
        local v = tonumber(self:GetValue()) or 0
        if v > 0 then callback(v) end
        fr:Remove()
    end

    local ok = vgui.Create("DButton", fr)
    ok:SetPos(10, 72)
    ok:SetSize(120, 28)
    ok:SetText("Onayla")
    function ok:DoClick()
        local v = tonumber(ent:GetValue()) or 0
        if v > 0 then callback(v) end
        fr:Remove()
    end

    local cancel = vgui.Create("DButton", fr)
    cancel:SetPos(148, 72)
    cancel:SetSize(120, 28)
    cancel:SetText("İptal")
    function cancel:DoClick()
        fr:Remove()
    end
end

-- ── Genel buton yardımcısı ──────────────────────────────────
local function mkBtn(parent, x, y, w, h, text, font, bgCol, hoverCol, onClick)
    local btn = vgui.Create("DButton", parent)
    btn:SetPos(x, y)
    btn:SetSize(w, h)
    btn:SetText(text)
    btn:SetFont(font or "fob_pb")
    btn:SetTextColor(C.txt)
    function btn:Paint(bw, bh)
        draw.RoundedBox(5, 0, 0, bw, bh, self:IsHovered() and (hoverCol or C.btnH) or (bgCol or C.btn))
    end
    function btn:DoClick()
        onClick()
    end
    return btn
end

-- ── DPanel bazlı pencere ─────────────────────────────────────
local function createFobPanel()
    local data = FOB_SYSTEM.currentFOBData
    if not data then return end

    local W, H   = 520, 480
    local td     = FOB_TEAMS[data.teamID] or {}
    local fobIdx = data.entIndex

    -- Ana panel (DPanel = event sorunsuz)
    local frm = vgui.Create("DPanel")
    frm:SetSize(W, H)
    frm:Center()
    frm:MakePopup()
    frm:SetMouseInputEnabled(true)

    -- Sürükleme
    frm._drag, frm._dx, frm._dy = false, 0, 0
    function frm:OnMousePressed(mc)
        if mc == MOUSE_LEFT then
            local mx, my = gui.MousePos()
            local fx, fy = self:GetPos()
            if my - fy < 52 then   -- sadece başlık barından sürükle
                self._drag = true
                self._dx   = mx - fx
                self._dy   = my - fy
            end
        end
    end
    function frm:OnMouseReleased(mc)
        if mc == MOUSE_LEFT then self._drag = false end
    end
    function frm:Think()
        if self._drag then
            local mx, my = gui.MousePos()
            self:SetPos(mx - self._dx, my - self._dy)
        end
    end

    function frm:Paint(pw, ph)
        local tc = td.color or Color(50,80,150)
        draw.RoundedBox(10, 0, 0, pw, ph, C.bg)
        draw.RoundedBox(10, 1, 1, pw-2, ph-2, C.bgL)
        -- Başlık alanı
        draw.RoundedBoxEx(10, 0, 0, pw, 52, C.hdr, true, true, false, false)
        surface.SetDrawColor(tc.r, tc.g, tc.b, 190)
        surface.DrawRect(0, 52, pw, 2)
        draw.SimpleText(data.name, "fob_pt", 14, 13, C.txt)
        local lvd = FOB_LEVELS[data.level or 1] or FOB_LEVELS[1]
        draw.SimpleText("Sv." .. tostring(data.level) .. " – " .. lvd.name, "fob_ps", 14, 34, C.gold)
        if td.name then draw.SimpleText(td.name, "fob_pl", pw-14, 14, tc, TEXT_ALIGN_RIGHT) end

        -- HP bar
        local hp, maxHp = data.hp or 0, data.maxHp or 1
        local hpFrac    = math.Clamp(hp / maxHp, 0, 1)
        local hpCol     = hpFrac > 0.6 and Color(55,195,75) or (hpFrac > 0.3 and Color(215,175,40) or Color(205,48,48))
        draw.RoundedBox(3, 10, 58, pw-20, 10, Color(22,28,48))
        draw.RoundedBox(3, 12, 60, math.max(3, (pw-24)*hpFrac), 6, hpCol)
        draw.SimpleText(string.format("HP: %d / %d", hp, maxHp), "fob_ps", 12, 72, C.dim)

        -- Ele geçirme uyarısı
        local fobEnt = ents.GetByIndex(data.entIndex or 0)
        if IsValid(fobEnt) and fobEnt:GetFobCapturing() then
            draw.SimpleText("⚠ ELE GEÇİRİLİYOR!", "fob_pl", pw-14, 60, Color(235,95,30), TEXT_ALIGN_RIGHT)
        end

        -- Takım deposu özet şeridi
        local res = FOB_SYSTEM.teamResources[data.teamID] or {}
        local n   = #FOB_RESOURCE_ORDER
        for i, rk in ipairs(FOB_RESOURCE_ORDER) do
            local rd  = FOB_RESOURCES[rk]
            local amt = res[rk] or 0
            local x   = 10 + (i-1)*((pw-20)/n)
            local cw  = (pw-24)/n
            draw.SimpleText(rd.displayName, "fob_ps", x+cw/2, 90, rd.color, TEXT_ALIGN_CENTER)
            draw.SimpleText(FOB_SYSTEM.formatNum(amt), "fob_pb", x+cw/2, 106, C.txt, TEXT_ALIGN_CENTER)
        end
        surface.SetDrawColor(C.line.r, C.line.g, C.line.b, 180)
        surface.DrawRect(10, 126, pw-20, 1)
        draw.SimpleText("Takım Deposu", "fob_ps", 14, 130, C.dim)
    end

    -- Kapatma butonu — onClick içinde frm'i yakala (closure)
    mkBtn(frm, W-30, 14, 18, 18, "✕", "fob_pb", Color(70,25,25), C.red, function()
        frm:Remove()
    end)

    -- ── İçerik scroll ──
    local sc = vgui.Create("DScrollPanel", frm)
    sc:SetPos(10, 146)
    sc:SetSize(W-20, H-156)
    local sb = sc:GetVBar()
    function sb:Paint(sw, sh) draw.RoundedBox(3,2,0,sw-4,sh,Color(28,35,55)) end
    function sb.btnGrip:Paint(sw,sh) draw.RoundedBox(3,2,0,sw-4,sh,Color(65,85,130)) end
    function sb.btnUp:Paint()   end
    function sb.btnDown:Paint() end

    local sw = W - 20

    if data.isFriend then

        -- Bölüm başlığı
        local lbl = vgui.Create("DLabel", sc)
        lbl:SetText("FOB Yerel Depoları")
        lbl:SetFont("fob_pl")
        lbl:SetTextColor(C.gold)
        lbl:SetPos(6, 4)
        lbl:SetSize(sw-16, 20)

        local ry = 28
        for _, rk in ipairs(FOB_RESOURCE_ORDER) do
            local rd     = FOB_RESOURCES[rk]
            local fobAmt = data.fobResources[rk] or 0
            local maxFOB = rd.maxFOB

            local row = vgui.Create("DPanel", sc)
            row:SetPos(0, ry)
            row:SetSize(sw-8, 42)

            -- Paint — tüm değerleri upvalue olarak yakala
            local rk_  = rk
            local fA_  = fobAmt
            local mF_  = maxFOB
            function row:Paint(rw, rh)
                draw.RoundedBox(5, 0, 0, rw, rh, C.btn)
                local col = FOB_RESOURCES[rk_].color
                local mat = Material(FOB_RESOURCES[rk_].icon, "smooth")
                if mat then
                    surface.SetMaterial(mat)
                    surface.SetDrawColor(col.r, col.g, col.b, 200)
                    surface.DrawTexturedRect(6, 5, 30, 30)
                end
                draw.SimpleText(FOB_RESOURCES[rk_].displayName, "fob_pl", 42, rh/2-7, C.txt)
                draw.SimpleText("FOB: "..FOB_SYSTEM.formatNum(fA_).." / "..mF_, "fob_ps", 42, rh/2+7, col)
                local frac = math.Clamp(fA_/mF_, 0, 1)
                draw.RoundedBox(3, 42, rh-6, rw-200, 4, Color(35,40,62))
                draw.RoundedBox(3, 42, rh-6, math.max(2,(rw-202)*frac), 4, col)
            end

            -- FOB'a gönder — fobIdx ve rk_'yı upvalue olarak yakala
            local _rk = rk
            mkBtn(row, sw-158, 5, 70, 32, "↑ Gönder", "fob_ps",
                Color(26,80,42), C.green, function()
                    FOB_SYSTEM.askAmount("FOB'a Gönder – "..rd.displayName, function(amt)
                        net.Start("fob_deposit_to_fob")
                            net.WriteUInt(fobIdx, 16)
                            net.WriteString(_rk)
                            net.WriteUInt(amt, 16)
                        net.SendToServer()
                    end)
                end)

            -- FOB'dan çek
            mkBtn(row, sw-82, 5, 70, 32, "↓ Çek", "fob_ps",
                Color(75,25,25), C.red, function()
                    FOB_SYSTEM.askAmount("FOB'dan Çek – "..rd.displayName, function(amt)
                        net.Start("fob_withdraw_from_fob")
                            net.WriteUInt(fobIdx, 16)
                            net.WriteString(_rk)
                            net.WriteUInt(amt, 16)
                        net.SendToServer()
                    end)
                end)

            ry = ry + 46
        end

        -- Upgrade / Tamir butonları
        local nextLvl = FOB_LEVELS[data.level + 1]
        if nextLvl then
            mkBtn(sc, 0, ry+4, (sw-14)/2, 36, "⬆ Yükselt: "..nextLvl.name, "fob_pb",
                C.blue, Color(48,98,168), function()
                    net.Start("fob_upgrade")
                        net.WriteUInt(fobIdx, 16)
                    net.SendToServer()
                end)
        end

        local repX = nextLvl and ((sw-14)/2+8) or 0
        local repW = nextLvl and (sw-14)/2 or sw-8
        mkBtn(sc, repX, ry+4, repW, 36, "🔧 Tamir (+100 HP)", "fob_pb",
            Color(28,88,44), C.green, function()
                net.Start("fob_repair")
                    net.WriteUInt(fobIdx, 16)
                net.SendToServer()
            end)

    else
        -- Düşman FOB
        local p = vgui.Create("DPanel", sc)
        p:SetPos(0, 8) ; p:SetSize(sw-8, 80)
        function p:Paint(pw, ph)
            draw.RoundedBox(6, 0, 0, pw, ph, Color(70,18,18,210))
            draw.SimpleText("Bu FOB düşmana ait!", "fob_pt", pw/2, 22, C.txt, TEXT_ALIGN_CENTER)
            draw.SimpleText("Ele geçirmek için bölgede "..FOB_CONFIG.captureAttackers.." oyuncu gerekli.",
                "fob_ps", pw/2, 50, C.dim, TEXT_ALIGN_CENTER)
        end
    end

    FOB_SYSTEM.mainPanelRef = frm
end

-- ── cl_network'ten çağrılır ──────────────────────────────────
function FOB_SYSTEM.openFobPanel()
    if IsValid(FOB_SYSTEM.mainPanelRef) then
        FOB_SYSTEM.mainPanelRef:Remove()
    end
    createFobPanel()
end
