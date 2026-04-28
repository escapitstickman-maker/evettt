-- FOB Lojistik - Server Ana Mantık
if not SERVER then return end

hook.Add("Initialize", "fob_system_init", function()
    FOB_SYSTEM.initResources()
    FOB_SYSTEM.loadSave()

    timer.Create("fob_production", FOB_PRODUCTION_INTERVAL, 0, function()
        FOB_SYSTEM.runProduction()
    end)

    timer.Create("fob_upkeep", 60, 0, function()
        FOB_SYSTEM.runUpkeep()
    end)

    timer.Create("fob_sync_tick", 5, 0, function()
        FOB_SYSTEM.syncAll()
        FOB_SYSTEM.syncFOBList()
    end)

    timer.Create("fob_autosave", 300, 0, function()
        FOB_SYSTEM.saveData()
    end)

    print("[FOB] Lojistik sistemi başlatıldı.")
end)

-- ============================================================
-- ÜRETİM
-- ============================================================
function FOB_SYSTEM.runProduction()
    for t = 1, 2 do
        local hasFOB = false
        for _, fob in ipairs(ents.FindByClass("fob_base")) do
            if IsValid(fob) and fob:GetFobTeamID() == t then hasFOB = true break end
        end
        if hasFOB then
            for res, amt in pairs(FOB_PRODUCTION) do
                FOB_SYSTEM.addResource(t, res, amt)
            end
        end
    end
end

-- ============================================================
-- UPKEEP
-- ============================================================
function FOB_SYSTEM.runUpkeep()
    for t = 1, 2 do
        local count = 0
        for _, fob in ipairs(ents.FindByClass("fob_base")) do
            if IsValid(fob) and fob:GetFobTeamID() == t then count = count + 1 end
        end
        if count > 0 then
            for res, costPerFOB in pairs(FOB_UPKEEP_PER_FOB) do
                local cur = FOB_SYSTEM.getResource(t, res)
                FOB_SYSTEM.resources[t][res] = math.max(0, cur - costPerFOB * count)
            end
            FOB_SYSTEM.syncResources(t)
        end
    end
end

-- ============================================================
-- SPAWN MALİYETİ
-- ============================================================
hook.Add("PlayerSpawn", "fob_spawn_cost", function(ply, transitioning)
    if transitioning then return end
    local t = ply:GetFobTeam()
    if not t then return end
    local ok, miss = FOB_SYSTEM.spendResource(t, FOB_COSTS.spawn)
    if not ok then
        local rName = (FOB_RESOURCES[miss] or {}).displayName or miss
        FOB_SYSTEM.notify(ply, "warning", "Uyarı: " .. rName .. " yetersiz! Spawn maliyeti alınamadı.")
    end
end)

hook.Add("PlayerDisconnected", "fob_player_dc", function(ply)
    local uid = ply:UserID()
    if FOB_SYSTEM.playerCarry[uid] then
        local t = ply:GetFobTeam()
        if t then
            for res, amt in pairs(FOB_SYSTEM.playerCarry[uid]) do
                if amt > 0 then FOB_SYSTEM.addResource(t, res, amt) end
            end
        end
        FOB_SYSTEM.playerCarry[uid] = nil
    end
end)

hook.Add("PlayerInitialSpawn", "fob_player_init", function(ply)
    timer.Simple(2, function()
        if IsValid(ply) then
            FOB_SYSTEM.syncToPlayer(ply)
            FOB_SYSTEM.syncFOBList()
        end
    end)
end)

-- ============================================================
-- KAYDET / YÜKLE
-- ============================================================
function FOB_SYSTEM.saveData()
    local data = { resources = FOB_SYSTEM.resources, timestamp = os.time() }
    file.Write("fob_resources.json", util.TableToJSON(data))
end

function FOB_SYSTEM.loadSave()
    if not file.Exists("fob_resources.json", "DATA") then
        FOB_SYSTEM.initResources()
        return
    end
    local data = util.JSONToTable(file.Read("fob_resources.json", "DATA"))
    if data and data.resources then
        for t = 1, 2 do
            FOB_SYSTEM.resources[t] = data.resources[t] or {}
            for res in pairs(FOB_RESOURCES) do
                if not FOB_SYSTEM.resources[t][res] then
                    FOB_SYSTEM.resources[t][res] = FOB_STARTING_RESOURCES[res] or 0
                end
            end
        end
        print("[FOB] Kayıt yüklendi.")
    else
        FOB_SYSTEM.initResources()
    end
end

hook.Add("ShutDown", "fob_shutdown_save", function()
    FOB_SYSTEM.saveData()
end)

-- ============================================================
-- ADMIN KOMUTLARI
-- ============================================================
concommand.Add("fob_give", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    local t    = tonumber(args[1]) or 1
    local res  = args[2] or "yakit"
    local amt  = tonumber(args[3]) or 1000
    if not FOB_RESOURCES[res] then
        if IsValid(ply) then ply:PrintMessage(HUD_PRINTCENTER, "Geçersiz kaynak: " .. res) end
        return
    end
    FOB_SYSTEM.addResource(t, res, amt)
    local msg = string.format("Takım %d +%d %s", t, amt, res)
    if IsValid(ply) then ply:PrintMessage(HUD_PRINTCENTER, msg) end
    print("[FOB] " .. msg)
end)

concommand.Add("fob_reset", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    for t = 1, 2 do
        for res, startAmt in pairs(FOB_STARTING_RESOURCES) do
            FOB_SYSTEM.resources[t][res] = startAmt
        end
        FOB_SYSTEM.syncResources(t)
    end
    print("[FOB] Kaynaklar sıfırlandı.")
end)

concommand.Add("fob_save", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then return end
    FOB_SYSTEM.saveData()
    print("[FOB] Manuel kayıt yapıldı.")
end)
