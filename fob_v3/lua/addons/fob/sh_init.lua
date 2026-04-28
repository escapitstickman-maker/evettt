-- FOB Lojistik Sistemi - Ortak Init (net kütüphanesi, dış bağımlılık yok)

FOB_SYSTEM = FOB_SYSTEM or {}

if CLIENT then
    FOB_SYSTEM.teamResources = { [1] = {}, [2] = {} }
    FOB_SYSTEM.playerCarry   = {}
    FOB_SYSTEM.fobList       = {}
    FOB_SYSTEM.notifications = {}
    FOB_SYSTEM.captureAlert  = nil
    FOB_SYSTEM.nearestFOB    = nil
end

-- ============================================================
-- NET STRING TANIMLARI (server tarafında çağrılır)
-- ============================================================
local NET_STRINGS = {
    -- Server -> Client
    "fob_res_update",
    "fob_carry_update",
    "fob_fob_list",
    "fob_open_panel_data",
    "fob_open_panel_direct",
    "fob_captured",
    "fob_notify",
    "fob_notify_team",
    -- Client -> Server
    "fob_req_open_panel",
    "fob_deposit_to_fob",
    "fob_withdraw_from_fob",
    "fob_player_load",
    "fob_player_unload",
    "fob_vehicle_load",
    "fob_vehicle_unload",
    "fob_vehicle_unload_hq",
    "fob_upgrade",
    "fob_repair",
}

if SERVER then
    for _, s in ipairs(NET_STRINGS) do
        util.AddNetworkString(s)
    end
end

-- ============================================================
-- META FONKSİYONLAR
-- ============================================================
local plyMeta = FindMetaTable("Player")
local entMeta = FindMetaTable("Entity")

function plyMeta:GetFobTeam()
    local col = team.GetColor(self:Team())
    local key = string.format("%d %d %d %d", col.r, col.g, col.b, col.a)
    return FOB_TEAM_COLORS[key]
end

function plyMeta:IsInFobTeam(fobEnt)
    if not IsValid(fobEnt) then return false end
    return self:GetFobTeam() == fobEnt:GetFobTeamID()
end

-- FOB NW alıcılar
function entMeta:GetFobTeamID()    return self:GetNWInt("fob_team", 0)           end
function entMeta:GetFobName()      return self:GetNWString("fob_name", "FOB")    end
function entMeta:GetFobHealth()    return self:GetNWInt("fob_hp", 0)             end
function entMeta:GetFobMaxHealth() return self:GetNWInt("fob_maxhp", 1000)       end
function entMeta:GetFobLevel()     return self:GetNWInt("fob_level", 1)          end
function entMeta:GetFobCapturing() return self:GetNWBool("fob_capturing", false) end
function entMeta:GetFobCaptureVal()return self:GetNWInt("fob_capval", 0)         end
function entMeta:GetFobCapturer()  return self:GetNWInt("fob_capturer", 0)       end
function entMeta:GetFobAreaRadius()return self:GetNWInt("fob_radius", 1500)      end
function entMeta:GetFobResource(res) return self:GetNWInt("fob_res_" .. res, 0) end

-- ============================================================
-- YARDIMCI FONKSİYONLAR
-- ============================================================
function FOB_SYSTEM.formatNum(n)
    n = math.floor(n or 0)
    if n >= 1000000 then return string.format("%.1fM", n / 1000000)
    elseif n >= 1000 then return string.format("%.1fK", n / 1000)
    else return tostring(n) end
end

function FOB_SYSTEM.getPlayersNear(fob, radius)
    radius = radius or fob:GetFobAreaRadius()
    local friends, enemies = {}, {}
    local fobTeam = fob:GetFobTeamID()
    for _, v in ipairs(ents.FindInSphere(fob:GetPos(), radius)) do
        if IsValid(v) and v:IsPlayer() and v:Alive() then
            local pt = v:GetFobTeam()
            if pt then
                if pt == fobTeam then table.insert(friends, v)
                else table.insert(enemies, v) end
            end
        end
    end
    return friends, enemies
end

function FOB_SYSTEM.getNearestFOBEnt(ply, maxDist)
    maxDist = maxDist or FOB_CONFIG.transferRadius
    local nearest, nearDist = nil, math.huge
    for _, fob in ipairs(ents.FindByClass("fob_base")) do
        if IsValid(fob) then
            local d = ply:GetPos():Distance(fob:GetPos())
            if d < maxDist and d < nearDist then
                nearest = fob
                nearDist = d
            end
        end
    end
    return nearest, nearDist
end

-- ============================================================
-- SERVER KAYNAK YÖNETİMİ
-- ============================================================
if SERVER then
    FOB_SYSTEM.resources   = FOB_SYSTEM.resources   or { [1] = {}, [2] = {} }
    FOB_SYSTEM.playerCarry = FOB_SYSTEM.playerCarry or {}
    FOB_SYSTEM.vehicleCarry= FOB_SYSTEM.vehicleCarry or {}

    function FOB_SYSTEM.initResources()
        for t = 1, 2 do
            FOB_SYSTEM.resources[t] = FOB_SYSTEM.resources[t] or {}
            for res in pairs(FOB_RESOURCES) do
                if not FOB_SYSTEM.resources[t][res] then
                    FOB_SYSTEM.resources[t][res] = FOB_STARTING_RESOURCES[res] or 0
                end
            end
        end
    end

    function FOB_SYSTEM.getResource(teamID, res)
        return (FOB_SYSTEM.resources[teamID] or {})[res] or 0
    end

    function FOB_SYSTEM.addResource(teamID, res, amount)
        if not FOB_SYSTEM.resources[teamID] then return end
        local maxV = (FOB_RESOURCES[res] or {}).maxStack or 99999
        local cur  = FOB_SYSTEM.resources[teamID][res] or 0
        FOB_SYSTEM.resources[teamID][res] = math.Clamp(cur + amount, 0, maxV)
        FOB_SYSTEM.syncResources(teamID)
    end

    function FOB_SYSTEM.spendResource(teamID, costs)
        for res, amount in pairs(costs) do
            if FOB_SYSTEM.getResource(teamID, res) < amount then return false, res end
        end
        for res, amount in pairs(costs) do
            FOB_SYSTEM.resources[teamID][res] = FOB_SYSTEM.resources[teamID][res] - amount
        end
        FOB_SYSTEM.syncResources(teamID)
        return true
    end

    -- Net üzerinden tüm oyunculara kaynak gönder
    function FOB_SYSTEM.syncResources(teamID)
        net.Start("fob_res_update")
            net.WriteUInt(teamID, 4)
            net.WriteTable(FOB_SYSTEM.resources[teamID])
        net.Broadcast()
    end

    function FOB_SYSTEM.syncAll()
        FOB_SYSTEM.syncResources(1)
        FOB_SYSTEM.syncResources(2)
    end

    function FOB_SYSTEM.syncToPlayer(ply)
        for t = 1, 2 do
            net.Start("fob_res_update")
                net.WriteUInt(t, 4)
                net.WriteTable(FOB_SYSTEM.resources[t])
            net.Send(ply)
        end
    end

    -- Oyuncu taşıma
    function FOB_SYSTEM.getPlayerCarry(ply, res)
        local uid = ply:UserID()
        return (FOB_SYSTEM.playerCarry[uid] or {})[res] or 0
    end

    function FOB_SYSTEM.setPlayerCarry(ply, res, amount)
        local uid = ply:UserID()
        FOB_SYSTEM.playerCarry[uid] = FOB_SYSTEM.playerCarry[uid] or {}
        FOB_SYSTEM.playerCarry[uid][res] = math.max(0, amount)
        net.Start("fob_carry_update")
            net.WriteTable(FOB_SYSTEM.playerCarry[uid])
        net.Send(ply)
    end

    -- Araç taşıma
    function FOB_SYSTEM.getVehicleCarry(veh, res)
        local eid = veh:EntIndex()
        return (FOB_SYSTEM.vehicleCarry[eid] or {})[res] or 0
    end

    function FOB_SYSTEM.addVehicleCarry(veh, res, amount)
        local eid = veh:EntIndex()
        FOB_SYSTEM.vehicleCarry[eid] = FOB_SYSTEM.vehicleCarry[eid] or {}
        local maxV = (FOB_RESOURCES[res] or {}).maxVehicle or 0
        local cur  = FOB_SYSTEM.vehicleCarry[eid][res] or 0
        FOB_SYSTEM.vehicleCarry[eid][res] = math.Clamp(cur + amount, 0, maxV)
    end

    function FOB_SYSTEM.getVehicleCarryAll(veh)
        return FOB_SYSTEM.vehicleCarry[veh:EntIndex()] or {}
    end

    -- FOB listesini tüm oyunculara gönder
    function FOB_SYSTEM.syncFOBList()
        local fobData = {}
        for _, fob in ipairs(ents.FindByClass("fob_base")) do
            if IsValid(fob) then
                local rdata = {}
                for _, r in ipairs(FOB_RESOURCE_ORDER) do
                    rdata[r] = fob:GetFobResource(r)
                end
                table.insert(fobData, {
                    entIndex  = fob:EntIndex(),
                    name      = fob:GetFobName(),
                    teamID    = fob:GetFobTeamID(),
                    hp        = fob:GetFobHealth(),
                    maxHp     = fob:GetFobMaxHealth(),
                    level     = fob:GetFobLevel(),
                    resources = rdata,
                })
            end
        end
        net.Start("fob_fob_list")
            net.WriteTable(fobData)
        net.Broadcast()
    end

    -- Notify gönder
    function FOB_SYSTEM.notify(ply, msgType, msg)
        net.Start("fob_notify")
            net.WriteString(msgType)
            net.WriteString(msg)
        net.Send(ply)
    end

    function FOB_SYSTEM.notifyTeam(teamID, msgType, msg)
        net.Start("fob_notify_team")
            net.WriteUInt(teamID, 4)
            net.WriteString(msgType)
            net.WriteString(msg)
        net.Broadcast()
    end
end
