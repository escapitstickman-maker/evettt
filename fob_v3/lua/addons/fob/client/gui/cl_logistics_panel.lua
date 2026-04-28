-- FOB Lojistik Panel (DPanel bazlı)
if not CLIENT then return end

local C = {
    bg=Color(11,15,26,248), bgL=Color(18,24,42,245),
    hdr=Color(26,34,58,255), card=Color(22,30,52,235),
    cardH=Color(30,40,65,245), txt=Color(220,225,238),
    dim=Color(120,132,158), gold=Color(235,192,55),
    green=Color(33,105,52,255), red=Color(195,50,50,255),
    blue=Color(50,110,210,255), line=Color(40,50,80),
}

local function mkBtn(parent, x, y, w, h, label, font, bg, hov, onClick)
    local btn = vgui.Create("DButton", parent)
    btn:SetPos(x,y) ; btn:SetSize(w,h)
    btn:SetText(label) ; btn:SetFont(font or "fob_pb") ; btn:SetTextColor(C.txt)
    function btn:Paint(bw,bh) draw.RoundedBox(4,0,0,bw,bh,self:IsHovered() and (hov or C.card) or (bg or C.card)) end
    function btn:DoClick() onClick() end
    return btn
end

function FOB_SYSTEM.openLogisticsPanel()
    if IsValid(FOB_SYSTEM.logisticsPanelRef) then
        FOB_SYSTEM.logisticsPanelRef:Remove()
        FOB_SYSTEM.logisticsPanelRef = nil
        return
    end

    local W, H = 480, 560
    local mode = "player"

    local frm = vgui.Create("DPanel")
    frm:SetSize(W,H)
    frm:SetPos(ScrW()-W-18, ScrH()/2-H/2)
    frm:MakePopup()
    frm:SetMouseInputEnabled(true)
    FOB_SYSTEM.logisticsPanelRef = frm

    -- Sürükleme
    frm._drag,frm._dx,frm._dy = false,0,0
    function frm:OnMousePressed(mc)
        if mc==MOUSE_LEFT then
            local mx,my=gui.MousePos() ; local fx,fy=self:GetPos()
            if my-fy<42 then self._drag=true ; self._dx,self._dy=mx-fx,my-fy end
        end
    end
    function frm:OnMouseReleased(mc) if mc==MOUSE_LEFT then self._drag=false end end
    function frm:Think()
        if self._drag then
            local mx,my=gui.MousePos()
            self:SetPos(mx-self._dx,my-self._dy)
        end
        -- Yakın FOB güncelle
        local ply=LocalPlayer() ; local myT=ply:GetFobTeam()
        local closest,closestD=nil,FOB_CONFIG.transferRadius
        for _,fob in ipairs(FOB_SYSTEM.fobList or {}) do
            if fob.teamID==myT then
                local fe=ents.GetByIndex(fob.entIndex)
                if IsValid(fe) then
                    local d=ply:GetPos():Distance(fe:GetPos())
                    if d<closestD then closest=fob ; closestD=d end
                end
            end
        end
        FOB_SYSTEM.nearestFOB=closest
    end
    function frm:Paint(pw,ph)
        draw.RoundedBox(10,0,0,pw,ph,C.bg)
        draw.RoundedBox(10,1,1,pw-2,ph-2,C.bgL)
        draw.RoundedBoxEx(10,0,0,pw,42,C.hdr,true,true,false,false)
        surface.SetDrawColor(C.line.r,C.line.g,C.line.b,175)
        surface.DrawRect(0,42,pw,1)
        draw.SimpleText("Lojistik Panel","fob_pt",12,10,C.gold)
        draw.SimpleText("[B] Kapat","fob_ps",pw-12,14,C.dim,TEXT_ALIGN_RIGHT)
    end
    function frm:OnRemove()
        FOB_SYSTEM.logisticsPanelRef=nil
    end

    -- Kapat
    mkBtn(frm, W-30,11,18,18,"✕","fob_pb",Color(65,22,22),C.red, function()
        frm:Remove()
    end)

    -- ── Mod tabları ──────────────────────────────────────────
    local tabBtns = {}
    for i,cfg in ipairs({{"player","Oyuncu"},{"vehicle","Lojistik Araç"}}) do
        local m,label = cfg[1],cfg[2]
        local tab = vgui.Create("DButton",frm)
        tab:SetPos(8+(i-1)*132,44) ; tab:SetSize(124,26)
        tab:SetText(label) ; tab:SetFont("fob_pb") ; tab:SetTextColor(C.txt)
        local m_=m
        function tab:Paint(bw,bh)
            draw.RoundedBox(5,0,0,bw,bh, mode==m_ and C.blue or C.card)
        end
        function tab:DoClick()
            mode = m_
            rebuildContent()
        end
        tabBtns[i]=tab
    end

    -- ── Scroll ──────────────────────────────────────────────
    local scroll
    local function makeScroll()
        if IsValid(scroll) then scroll:Remove() end
        scroll = vgui.Create("DScrollPanel",frm)
        scroll:SetPos(8,78) ; scroll:SetSize(W-16,H-86)
        local sb=scroll:GetVBar()
        function sb:Paint(sw,sh) draw.RoundedBox(3,2,0,sw-4,sh,Color(22,30,52)) end
        function sb.btnGrip:Paint(sw,sh) draw.RoundedBox(3,2,0,sw-4,sh,Color(62,82,125)) end
        function sb.btnUp:Paint()   end
        function sb.btnDown:Paint() end
    end

    local sw = W-16

    -- ── Durum satırı ─────────────────────────────────────────
    local function addStatusRow()
        local sp=vgui.Create("DPanel",scroll)
        sp:SetPos(0,2) ; sp:SetSize(sw-8,34)
        function sp:Paint(pw,ph)
            draw.RoundedBox(5,0,0,pw,ph,C.card)
            local nf=FOB_SYSTEM.nearestFOB
            if nf then draw.SimpleText("📍 "..nf.name.." yakınında","fob_ps",8,ph/2,C.green,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
            else draw.SimpleText("📍 FOB yok (yarıçap "..FOB_CONFIG.transferRadius.."ü.)","fob_ps",8,ph/2,C.red,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER) end
            if LocalPlayer():InVehicle() then
                draw.SimpleText("🚛 "..LocalPlayer():GetVehicle():GetClass(),"fob_ps",pw-8,ph/2,C.blue,TEXT_ALIGN_RIGHT,TEXT_ALIGN_CENTER)
            end
        end
    end

    -- ── Oyuncu modu ──────────────────────────────────────────
    local function buildPlayer(teamID)
        local carry=FOB_SYSTEM.playerCarry or {}
        local fobData=FOB_SYSTEM.nearestFOB

        local lbl=vgui.Create("DLabel",scroll)
        lbl:SetText("Taşıdıklarım") ; lbl:SetFont("fob_pl") ; lbl:SetTextColor(C.gold)
        lbl:SetPos(4,42) ; lbl:SetSize(sw-12,20)

        local ry=64
        for _,rk in ipairs(FOB_RESOURCE_ORDER) do
            local rd=FOB_RESOURCES[rk]
            local amt=carry[rk] or 0
            local maxC=rd.maxCarry

            local row=vgui.Create("DPanel",scroll) ; row:SetPos(0,ry) ; row:SetSize(sw-8,42)

            local rk_=rk ; local a_=amt ; local mc_=maxC ; local taşın_=maxC>0
            function row:Paint(rw,rh)
                draw.RoundedBox(5,0,0,rw,rh,C.card)
                local col=FOB_RESOURCES[rk_].color
                draw.SimpleText(FOB_RESOURCES[rk_].displayName,"fob_pl",10,rh/2-7,C.txt)
                if taşın_ then
                    draw.SimpleText(FOB_SYSTEM.formatNum(a_).." / "..mc_,"fob_ps",10,rh/2+6,col)
                    local frac=math.Clamp(a_/mc_,0,1)
                    draw.RoundedBox(3,145,rh-8,rw-295,5,Color(22,28,48))
                    draw.RoundedBox(3,145,rh-8,math.max(2,(rw-297)*frac),5,col)
                else
                    draw.SimpleText("(Taşınamaz)","fob_ps",rw/2,rh/2+6,C.dim,TEXT_ALIGN_CENTER)
                end
            end

            if maxC > 0 then
                local _rk=rk
                -- FOB'dan yükle
                mkBtn(row, sw-162,5,72,32,"← Yükle","fob_ps",Color(26,78,40),C.green, function()
                    if not fobData then FOB_SYSTEM.pushNotification("error","Yakında FOB yok.") return end
                    FOB_SYSTEM.askAmount("FOB'dan Yükle – "..rd.displayName, function(a)
                        net.Start("fob_player_load")
                            net.WriteUInt(fobData.entIndex,16)
                            net.WriteString(_rk)
                            net.WriteUInt(a,16)
                        net.SendToServer()
                    end)
                end)
                -- FOB'a bırak
                mkBtn(row, sw-86,5,74,32,"Bırak →","fob_ps",Color(72,24,24),C.red, function()
                    if not fobData then FOB_SYSTEM.pushNotification("error","Yakında FOB yok.") return end
                    net.Start("fob_player_unload")
                        net.WriteUInt(fobData.entIndex,16)
                        net.WriteString(_rk)
                    net.SendToServer()
                end)
            end
            ry=ry+46
        end
    end

    -- ── Araç modu ────────────────────────────────────────────
    local function buildVehicle(teamID)
        local ply=LocalPlayer()
        local fobData=FOB_SYSTEM.nearestFOB

        if not ply:InVehicle() then
            local l=vgui.Create("DLabel",scroll)
            l:SetText("Lojistik aracında değilsiniz.\n\nDesteklenen araçlar:\n"..table.concat(FOB_LOGISTICS_VEHICLES,"\n"))
            l:SetFont("fob_ps") ; l:SetTextColor(C.dim)
            l:SetPos(8,44) ; l:SetSize(sw-20,200) ; l:SetWrap(true)
            return
        end

        local veh=ply:GetVehicle()
        local isLogi=false
        for _,cls in ipairs(FOB_LOGISTICS_VEHICLES) do
            if veh:GetClass()==cls then isLogi=true break end
        end
        if not isLogi then
            local l=vgui.Create("DLabel",scroll)
            l:SetText("Bu araç ("..veh:GetClass()..") lojistik aracı değil.")
            l:SetFont("fob_pl") ; l:SetTextColor(C.red)
            l:SetPos(8,44) ; l:SetSize(sw-20,30)
            return
        end

        local lbl=vgui.Create("DLabel",scroll)
        lbl:SetText("Araç Yükü") ; lbl:SetFont("fob_pl") ; lbl:SetTextColor(C.gold)
        lbl:SetPos(4,42) ; lbl:SetSize(sw-12,20)

        local ry=64
        for _,rk in ipairs(FOB_RESOURCE_ORDER) do
            local rd=FOB_RESOURCES[rk] ; local maxV=rd.maxVehicle
            if maxV==0 then continue end

            local teamAmt=(FOB_SYSTEM.teamResources[teamID] or {})[rk] or 0
            local row=vgui.Create("DPanel",scroll) ; row:SetPos(0,ry) ; row:SetSize(sw-8,44)

            local rk_=rk ; local ta_=teamAmt ; local mv_=maxV
            function row:Paint(rw,rh)
                draw.RoundedBox(5,0,0,rw,rh,C.card)
                local col=FOB_RESOURCES[rk_].color
                draw.SimpleText(FOB_RESOURCES[rk_].displayName,"fob_pl",10,11,C.txt)
                draw.SimpleText("Maks: "..mv_,"fob_ps",10,28,col)
                draw.SimpleText("Depo: "..FOB_SYSTEM.formatNum(ta_),"fob_ps",150,28,C.dim)
            end

            local _rk=rk
            -- Depodan araca
            mkBtn(row, sw-162,5,72,34,"↑ Yükle","fob_ps",Color(26,78,40),C.green, function()
                FOB_SYSTEM.askAmount("Araca Yükle – "..rd.displayName, function(a)
                    net.Start("fob_vehicle_load")
                        net.WriteString(_rk)
                        net.WriteUInt(a,16)
                    net.SendToServer()
                end)
            end)
            -- FOB'a boşalt
            mkBtn(row, sw-86,5,74,34,"FOB'a ↓","fob_ps",C.blue,Color(48,95,168), function()
                if not fobData then FOB_SYSTEM.pushNotification("error","Yakında FOB yok.") return end
                net.Start("fob_vehicle_unload")
                    net.WriteUInt(fobData.entIndex,16)
                net.SendToServer()
            end)

            ry=ry+48
        end

        -- HQ teslim
        mkBtn(scroll, 0,ry+8,sw-8,40,"🏠 HQ'ya Tüm Yükü Teslim Et","fob_pb",
            Color(78,62,18),C.gold, function()
                net.Start("fob_vehicle_unload_hq")
                net.SendToServer()
            end)
    end

    rebuildContent = function()
        makeScroll()
        local ply=LocalPlayer()
        local teamID=ply:GetFobTeam() or 1
        addStatusRow()
        if mode=="player" then buildPlayer(teamID)
        else buildVehicle(teamID) end
    end

    rebuildContent()
end
