-- FOB Lojistik - Client Network (net kütüphanesi)
if not CLIENT then return end

-- ============================================================
-- KAYNAK GÜNCELLEMELERİ
-- ============================================================
net.Receive("fob_res_update", function()
    local teamID   = net.ReadUInt(4)
    local resources= net.ReadTable()
    FOB_SYSTEM.teamResources[teamID] = resources

    if IsValid(FOB_SYSTEM.resourcePanelRef) then
        FOB_SYSTEM.resourcePanelRef:Refresh()
    end
end)

net.Receive("fob_carry_update", function()
    FOB_SYSTEM.playerCarry = net.ReadTable() or {}
end)

-- ============================================================
-- FOB LİSTESİ
-- ============================================================
net.Receive("fob_fob_list", function()
    FOB_SYSTEM.fobList = net.ReadTable() or {}
end)

-- ============================================================
-- FOB PANELİ AÇ
-- ============================================================
net.Receive("fob_open_panel_data", function()
    local data = net.ReadTable()
    FOB_SYSTEM.currentFOBData = data

    if IsValid(FOB_SYSTEM.mainPanelRef) then
        FOB_SYSTEM.mainPanelRef:Remove()
    end
    FOB_SYSTEM.openFobPanel()
end)

net.Receive("fob_open_panel_direct", function()
    net.Start("fob_req_open_panel")
    net.SendToServer()
end)

-- ============================================================
-- ELE GEÇİRME
-- ============================================================
net.Receive("fob_captured", function()
    local entIndex  = net.ReadUInt(16)
    local newTeamID = net.ReadUInt(4)
    local fobName   = net.ReadString()
    local teamData  = FOB_TEAMS[newTeamID]
    if not teamData then return end

    local msg = string.format("'%s' FOB'u %s tarafından ele geçirildi!", fobName, teamData.name)
    FOB_SYSTEM.showCaptureAlert(msg, teamData.color)
    surface.PlaySound("buttons/button14.wav")
end)

-- ============================================================
-- BİLDİRİMLER
-- ============================================================
net.Receive("fob_notify", function()
    local msgType = net.ReadString()
    local msg     = net.ReadString()
    FOB_SYSTEM.pushNotification(msgType, msg)
end)

net.Receive("fob_notify_team", function()
    local teamID  = net.ReadUInt(4)
    local msgType = net.ReadString()
    local msg     = net.ReadString()
    if LocalPlayer():GetFobTeam() == teamID then
        FOB_SYSTEM.pushNotification(msgType, msg)
    end
end)

-- ============================================================
-- BİLDİRİM SİSTEMİ
-- ============================================================
function FOB_SYSTEM.pushNotification(msgType, msg)
    local colors = {
        success = Color(60, 200, 80),
        error   = Color(220, 50, 50),
        warning = Color(230, 160, 30),
        info    = Color(80, 150, 230),
    }
    table.insert(FOB_SYSTEM.notifications, 1, {
        msg   = msg,
        color = colors[msgType] or Color(255,255,255),
        born  = CurTime(),
        life  = 4,
    })
    while #FOB_SYSTEM.notifications > 5 do
        table.remove(FOB_SYSTEM.notifications)
    end
    surface.PlaySound("buttons/button17.wav")
end

function FOB_SYSTEM.showCaptureAlert(msg, col)
    FOB_SYSTEM.captureAlert = { msg = msg, color = col, born = CurTime(), life = 6 }
end

-- ============================================================
-- KONSOL KOMUTLARI
-- ============================================================
concommand.Add("fob_panel", function()
    net.Start("fob_req_open_panel")
    net.SendToServer()
end)

concommand.Add("fob_resources", function()
    FOB_SYSTEM.openResourcePanel()
end)

concommand.Add("fob_logistics", function()
    FOB_SYSTEM.openLogisticsPanel()
end)
