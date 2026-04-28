-- FOB Kaynak Paneli (DPanel bazlı)
if not CLIENT then return end

local C = {
    bg=Color(12,16,28,250), bgL=Color(20,26,45,245),
    hdr=Color(26,34,58,255), card=Color(22,30,52,238),
    cardH=Color(30,40,65,245), txt=Color(220,225,238),
    dim=Color(125,135,162), gold=Color(238,192,55),
    line=Color(40,50,80), red=Color(195,50,50,255),
    blue=Color(50,110,210,255),
}

function FOB_SYSTEM.openResourcePanel()
    if IsValid(FOB_SYSTEM.resourcePanelRef) then
        FOB_SYSTEM.resourcePanelRef:Remove()
        FOB_SYSTEM.resourcePanelRef = nil
        return
    end

    local W, H    = 700, 500
    local activeTab = LocalPlayer():GetFobTeam() or 1

    local frm = vgui.Create("DPanel")
    frm:SetSize(W, H)
    frm:Center()
    frm:MakePopup()
    frm:SetMouseInputEnabled(true)
    FOB_SYSTEM.resourcePanelRef = frm

    -- Sürükleme
    frm._drag, frm._dx, frm._dy = false, 0, 0
    function frm:OnMousePressed(mc)
        if mc == MOUSE_LEFT then
            local mx, my = gui.MousePos()
            local fx, fy = self:GetPos()
            if my - fy < 44 then
                self._drag = true
                self._dx, self._dy = mx-fx, my-fy
            end
        end
    end
    function frm:OnMouseReleased(mc) if mc==MOUSE_LEFT then self._drag=false end end
    function frm:Think()
        if self._drag then
            local mx,my = gui.MousePos()
            self:SetPos(mx-self._dx, my-self._dy)
        end
    end

    function frm:Paint(pw, ph)
        draw.RoundedBox(10,0,0,pw,ph,C.bg)
        draw.RoundedBox(10,1,1,pw-2,ph-2,C.bgL)
        draw.RoundedBoxEx(10,0,0,pw,44,C.hdr,true,true,false,false)
        surface.SetDrawColor(C.line.r,C.line.g,C.line.b,180)
        surface.DrawRect(0,44,pw,1)
        draw.SimpleText("FOB Kaynak Yönetimi","fob_pt",14,11,C.txt)
        surface.DrawRect(10,78,pw-20,1)
    end

    function frm:OnRemove()
        FOB_SYSTEM.resourcePanelRef = nil
    end

    -- Kapat
    local cb = vgui.Create("DButton", frm)
    cb:SetPos(W-30, 12) ; cb:SetSize(18,18) ; cb:SetText("✕")
    cb:SetFont("fob_pb") ; cb:SetTextColor(C.txt)
    function cb:Paint(bw,bh) draw.RoundedBox(4,0,0,bw,bh,self:IsHovered() and C.red or Color(65,22,22)) end
    function cb:DoClick() frm:Remove() end   -- frm yakalaması

    -- ── Takım tabları ──────────────────────────────────────────
    local tabs = {}
    for i=1,2 do
        local td  = FOB_TEAMS[i]
        local tab = vgui.Create("DButton", frm)
        tab:SetPos(10+(i-1)*145, 46) ; tab:SetSize(136,28)
        tab:SetText(td.name) ; tab:SetFont("fob_pb") ; tab:SetTextColor(C.txt)
        tabs[i] = tab
        local idx = i
        function tab:Paint(bw,bh)
            draw.RoundedBox(5,0,0,bw,bh, activeTab==idx and td.color or C.card)
            if activeTab==idx then surface.SetDrawColor(255,255,255,35) surface.DrawRect(0,0,bw,bh) end
        end
        function tab:DoClick()
            activeTab = idx
            rebuildContent()
        end
    end

    -- ── Scroll alanı ──────────────────────────────────────────
    local scroll
    local function makeScroll()
        if IsValid(scroll) then scroll:Remove() end
        scroll = vgui.Create("DScrollPanel", frm)
        scroll:SetPos(10,82) ; scroll:SetSize(W-20, H-92)
        local sb = scroll:GetVBar()
        function sb:Paint(sw,sh) draw.RoundedBox(3,2,0,sw-4,sh,Color(22,30,52)) end
        function sb.btnGrip:Paint(sw,sh) draw.RoundedBox(3,2,0,sw-4,sh,Color(62,82,125)) end
        function sb.btnUp:Paint()   end
        function sb.btnDown:Paint() end
        return scroll
    end

    local sw = W - 20

    rebuildContent = function()
        makeScroll()
        local res    = FOB_SYSTEM.teamResources[activeTab] or {}
        local teamID = activeTab

        -- ── Kaynak kartları ────────────────────────────────────
        local lbl = vgui.Create("DLabel", scroll)
        lbl:SetText("Takım Kaynak Deposu") ; lbl:SetFont("fob_pt") ; lbl:SetTextColor(C.gold)
        lbl:SetPos(6,4) ; lbl:SetSize(sw-16,22)

        local cw = (sw-32)/3
        for i, rk in ipairs(FOB_RESOURCE_ORDER) do
            local rd   = FOB_RESOURCES[rk]
            local amt  = res[rk] or 0
            local frac = math.Clamp(amt/rd.maxStack,0,1)
            local ci   = (i-1)%3
            local ri   = math.floor((i-1)/3)

            local card = vgui.Create("DPanel", scroll)
            card:SetPos(ci*(cw+6), 30+ri*96) ; card:SetSize(cw,88)

            local col_=rd.color ; local rk_=rk ; local a_=amt ; local f_=frac ; local mx_=rd.maxStack
            function card:Paint(pw,ph)
                draw.RoundedBox(8,0,0,pw,ph,self:IsHovered() and C.cardH or C.card)
                surface.SetDrawColor(col_.r,col_.g,col_.b,170)
                surface.DrawRect(0,0,pw,4)
                draw.SimpleText(FOB_RESOURCES[rk_].displayName,"fob_pl",pw/2,18,C.txt,TEXT_ALIGN_CENTER)
                draw.SimpleText(FOB_SYSTEM.formatNum(a_).." / "..FOB_SYSTEM.formatNum(mx_),"fob_ps",pw/2,38,col_,TEXT_ALIGN_CENTER)
                draw.RoundedBox(4,8,58,pw-16,12,Color(18,24,44))
                draw.RoundedBox(4,10,60,math.max(3,(pw-20)*f_),8,col_)
                draw.SimpleText(string.format("%%%.0f",f_*100),"fob_ps",pw/2,73,C.dim,TEXT_ALIGN_CENTER)
            end
        end

        -- ── Üretim ────────────────────────────────────────────
        local prodY = 30 + math.ceil(#FOB_RESOURCE_ORDER/3)*96 + 8
        local pl = vgui.Create("DLabel",scroll)
        pl:SetText("Üretim (Her "..FOB_PRODUCTION_INTERVAL.." sn)") ; pl:SetFont("fob_pl") ; pl:SetTextColor(C.gold)
        pl:SetPos(6,prodY) ; pl:SetSize(sw-16,20)

        local pp = vgui.Create("DPanel",scroll) ; pp:SetPos(0,prodY+22) ; pp:SetSize(sw-10,46)
        function pp:Paint(pw,ph)
            draw.RoundedBox(6,0,0,pw,ph,C.card)
            local n=5
            for i,rk in ipairs(FOB_RESOURCE_ORDER) do
                local rd=FOB_RESOURCES[rk] ; local x=(i-1)*pw/n+pw/n/2
                draw.SimpleText("+"..tostring(FOB_PRODUCTION[rk] or 0),"fob_pl",x,ph/2-8,rd.color,TEXT_ALIGN_CENTER)
                draw.SimpleText(rd.displayName,"fob_ps",x,ph/2+8,C.dim,TEXT_ALIGN_CENTER)
            end
        end

        -- ── Upkeep ────────────────────────────────────────────
        local upY = prodY+76
        local ul = vgui.Create("DLabel",scroll)
        ul:SetText("FOB Upkeep (FOB başına/dk)") ; ul:SetFont("fob_pl") ; ul:SetTextColor(C.red)
        ul:SetPos(6,upY) ; ul:SetSize(sw-16,20)

        local up = vgui.Create("DPanel",scroll) ; up:SetPos(0,upY+22) ; up:SetSize(sw-10,46)
        function up:Paint(pw,ph)
            draw.RoundedBox(6,0,0,pw,ph,C.card)
            for i,rk in ipairs(FOB_RESOURCE_ORDER) do
                local rd=FOB_RESOURCES[rk] ; local x=(i-1)*pw/5+pw/10
                draw.SimpleText("-"..tostring(FOB_UPKEEP_PER_FOB[rk] or 0),"fob_pl",x,ph/2-8,C.red,TEXT_ALIGN_CENTER)
                draw.SimpleText(rd.displayName,"fob_ps",x,ph/2+8,C.dim,TEXT_ALIGN_CENTER)
            end
        end

        -- ── FOB listesi ───────────────────────────────────────
        local fobY = upY+76
        local fl = vgui.Create("DLabel",scroll)
        fl:SetText("Takım FOB'ları") ; fl:SetFont("fob_pl") ; fl:SetTextColor(C.gold)
        fl:SetPos(6,fobY) ; fl:SetSize(sw-16,20)

        local fy=fobY+22 ; local found=false
        for _,fob in ipairs(FOB_SYSTEM.fobList or {}) do
            if fob.teamID==teamID then
                found=true
                local lvd=FOB_LEVELS[fob.level] or FOB_LEVELS[1]
                local row=vgui.Create("DPanel",scroll) ; row:SetPos(0,fy) ; row:SetSize(sw-10,38)
                local f_=fob
                function row:Paint(rw,rh)
                    draw.RoundedBox(5,0,0,rw,rh,C.card)
                    draw.SimpleText(f_.name,"fob_pl",10,rh/2,C.txt,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
                    draw.SimpleText("Sv."..f_.level.." | "..lvd.name,"fob_ps",190,rh/2,C.gold,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
                    local hpf=f_.maxHp>0 and f_.hp/f_.maxHp or 0
                    draw.SimpleText(string.format("HP: %d/%d",f_.hp,f_.maxHp),"fob_ps",rw-105,rh/2,
                        hpf>0.5 and Color(55,195,75) or Color(205,75,40),TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
                end
                fy=fy+42
            end
        end
        if not found then
            local nl=vgui.Create("DLabel",scroll)
            nl:SetText("Bu takıma ait FOB yok.") ; nl:SetFont("fob_pl") ; nl:SetTextColor(C.dim)
            nl:SetPos(8,fy) ; nl:SetSize(sw-20,28)
        end
    end

    rebuildContent()

    -- Dışarıdan güncelleme için
    frm.Refresh = function() rebuildContent() end
end
