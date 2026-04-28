-- FOB Lojistik - Server Network (net kütüphanesi)
if not SERVER then return end

-- ============================================================
-- PANELİ AÇ
-- ============================================================
net.Receive("fob_req_open_panel", function(len, ply)
    local t = ply:GetFobTeam()
    if not t then
        FOB_SYSTEM.notify(ply, "error", "Bu sisteme erişim için takıma ihtiyacınız var.")
        return
    end
    local fob = FOB_SYSTEM.getNearestFOBEnt(ply, FOB_CONFIG.transferRadius)
    if not fob then
        FOB_SYSTEM.notify(ply, "error", "Yakında FOB bulunamadı.")
        return
    end
    local rdata = {}
    for _, r in ipairs(FOB_RESOURCE_ORDER) do rdata[r] = fob:GetFobResource(r) end

    net.Start("fob_open_panel_data")
        net.WriteTable({
            entIndex     = fob:EntIndex(),
            name         = fob:GetFobName(),
            teamID       = fob:GetFobTeamID(),
            hp           = fob:GetFobHealth(),
            maxHp        = fob:GetFobMaxHealth(),
            level        = fob:GetFobLevel(),
            isFriend     = ply:IsInFobTeam(fob),
            fobResources = rdata,
            teamResources= FOB_SYSTEM.resources[t],
        })
    net.Send(ply)
end)

-- ============================================================
-- TAKIMDAN FOB'A GÖNDER
-- ============================================================
net.Receive("fob_deposit_to_fob", function(len, ply)
    local t          = ply:GetFobTeam()
    local fobIdx     = net.ReadUInt(16)
    local res        = net.ReadString()
    local amount     = net.ReadUInt(16)
    if not t or not FOB_RESOURCES[res] then return end

    local fob = ents.GetByIndex(fobIdx)
    if not IsValid(fob) or fob:GetClass() ~= "fob_base" then return end
    if not ply:IsInFobTeam(fob) then
        FOB_SYSTEM.notify(ply, "error", "Bu FOB sizin takımınıza ait değil.") return
    end
    if ply:GetPos():Distance(fob:GetPos()) > FOB_CONFIG.transferRadius then
        FOB_SYSTEM.notify(ply, "error", "FOB'a çok uzaktasınız.") return
    end

    local maxFOB  = FOB_RESOURCES[res].maxFOB
    local canAdd  = math.min(amount, maxFOB - fob:GetFobResource(res))
    if canAdd <= 0 then FOB_SYSTEM.notify(ply, "warning", "FOB deposu dolu.") return end

    local ok, miss = FOB_SYSTEM.spendResource(t, {[res] = canAdd})
    if not ok then
        FOB_SYSTEM.notify(ply, "error", "Yeterli " .. (FOB_RESOURCES[miss] or {}).displayName .. " yok.") return
    end
    fob:AddFobResource(res, canAdd)
    FOB_SYSTEM.notify(ply, "success", string.format("%d %s FOB'a aktarıldı.", canAdd, FOB_RESOURCES[res].displayName))
end)

-- ============================================================
-- FOB'DAN TAKIMA ÇEK
-- ============================================================
net.Receive("fob_withdraw_from_fob", function(len, ply)
    local t      = ply:GetFobTeam()
    local fobIdx = net.ReadUInt(16)
    local res    = net.ReadString()
    local amount = net.ReadUInt(16)
    if not t or not FOB_RESOURCES[res] then return end

    local fob = ents.GetByIndex(fobIdx)
    if not IsValid(fob) or fob:GetClass() ~= "fob_base" then return end
    if not ply:IsInFobTeam(fob) then return end
    if ply:GetPos():Distance(fob:GetPos()) > FOB_CONFIG.transferRadius then
        FOB_SYSTEM.notify(ply, "error", "FOB'a çok uzaktasınız.") return
    end

    local canTake = math.min(amount, fob:GetFobResource(res))
    if canTake <= 0 then FOB_SYSTEM.notify(ply, "warning", "FOB'da bu kaynaktan yok.") return end

    fob:AddFobResource(res, -canTake)
    FOB_SYSTEM.addResource(t, res, canTake)
    FOB_SYSTEM.notify(ply, "success", string.format("%d %s takım deposuna aktarıldı.", canTake, FOB_RESOURCES[res].displayName))
end)

-- ============================================================
-- OYUNCUYA YÜKLE
-- ============================================================
net.Receive("fob_player_load", function(len, ply)
    local fobIdx = net.ReadUInt(16)
    local res    = net.ReadString()
    local amount = net.ReadUInt(16)
    if not FOB_RESOURCES[res] then return end

    local maxCarry = FOB_RESOURCES[res].maxCarry
    if maxCarry == 0 then FOB_SYSTEM.notify(ply, "error", "Bu kaynak taşınamaz.") return end

    local fob = ents.GetByIndex(fobIdx)
    if not IsValid(fob) or not ply:IsInFobTeam(fob) then return end
    if ply:GetPos():Distance(fob:GetPos()) > FOB_CONFIG.transferRadius then return end

    amount = math.Clamp(amount, 0, maxCarry)
    local canLoad = math.min(amount, fob:GetFobResource(res))
    if canLoad <= 0 then FOB_SYSTEM.notify(ply, "warning", "FOB'da yeterli kaynak yok.") return end

    fob:AddFobResource(res, -canLoad)
    FOB_SYSTEM.setPlayerCarry(ply, res, FOB_SYSTEM.getPlayerCarry(ply, res) + canLoad)
    FOB_SYSTEM.notify(ply, "success", string.format("%d %s yüklendi.", canLoad, FOB_RESOURCES[res].displayName))
end)

-- ============================================================
-- OYUNCUDAN BOŞALT
-- ============================================================
net.Receive("fob_player_unload", function(len, ply)
    local fobIdx = net.ReadUInt(16)
    local res    = net.ReadString()
    local fob = ents.GetByIndex(fobIdx)
    if not IsValid(fob) or not ply:IsInFobTeam(fob) then return end
    if ply:GetPos():Distance(fob:GetPos()) > FOB_CONFIG.transferRadius then return end

    local amount   = FOB_SYSTEM.getPlayerCarry(ply, res)
    if amount <= 0 then FOB_SYSTEM.notify(ply, "warning", "Taşıdığınız bu kaynaktan yok.") return end

    local maxFOB  = FOB_RESOURCES[res].maxFOB
    local canDrop = math.min(amount, maxFOB - fob:GetFobResource(res))
    if canDrop <= 0 then FOB_SYSTEM.notify(ply, "warning", "FOB deposu dolu.") return end

    fob:AddFobResource(res, canDrop)
    FOB_SYSTEM.setPlayerCarry(ply, res, amount - canDrop)
    FOB_SYSTEM.notify(ply, "success", string.format("%d %s FOB'a bırakıldı.", canDrop, FOB_RESOURCES[res].displayName))
end)

-- ============================================================
-- ARAÇTAN FOB'A BOŞALT
-- ============================================================
net.Receive("fob_vehicle_unload", function(len, ply)
    local fobIdx = net.ReadUInt(16)
    if not ply:InVehicle() then FOB_SYSTEM.notify(ply, "error", "Araçta değilsiniz.") return end

    local veh = ply:GetVehicle()
    if not IsValid(veh) then return end

    local fob = ents.GetByIndex(fobIdx)
    if not IsValid(fob) or not ply:IsInFobTeam(fob) then return end
    if veh:GetPos():Distance(fob:GetPos()) > FOB_CONFIG.vehicleLoadRadius then
        FOB_SYSTEM.notify(ply, "error", "FOB'a daha yakın gidin.") return
    end

    local carry = FOB_SYSTEM.getVehicleCarryAll(veh)
    local unloaded = {}
    for res, amt in pairs(carry) do
        if amt > 0 then
            local maxFOB  = FOB_RESOURCES[res].maxFOB
            local canDrop = math.min(amt, maxFOB - fob:GetFobResource(res))
            if canDrop > 0 then
                fob:AddFobResource(res, canDrop)
                FOB_SYSTEM.vehicleCarry[veh:EntIndex()][res] = amt - canDrop
                table.insert(unloaded, canDrop .. " " .. FOB_RESOURCES[res].displayName)
            end
        end
    end
    if #unloaded > 0 then
        FOB_SYSTEM.notify(ply, "success", "Boşaltıldı: " .. table.concat(unloaded, ", "))
    else
        FOB_SYSTEM.notify(ply, "warning", "Boşaltılacak kaynak yok veya FOB deposu dolu.")
    end
end)

-- ============================================================
-- ARAÇTAN HQ'YA BOŞALT
-- ============================================================
net.Receive("fob_vehicle_unload_hq", function(len, ply)
    local t = ply:GetFobTeam()
    if not t then return end
    if not ply:InVehicle() then FOB_SYSTEM.notify(ply, "error", "Araçta değilsiniz.") return end

    local veh = ply:GetVehicle()
    if not IsValid(veh) then return end

    local carry = FOB_SYSTEM.getVehicleCarryAll(veh)
    local unloaded = {}
    for res, amt in pairs(carry) do
        if amt > 0 then
            FOB_SYSTEM.addResource(t, res, amt)
            FOB_SYSTEM.vehicleCarry[veh:EntIndex()][res] = 0
            table.insert(unloaded, amt .. " " .. FOB_RESOURCES[res].displayName)
        end
    end
    if #unloaded > 0 then
        FOB_SYSTEM.notify(ply, "success", "HQ'ya teslim: " .. table.concat(unloaded, ", "))
    else
        FOB_SYSTEM.notify(ply, "warning", "Araçta kaynak yok.")
    end
end)

-- ============================================================
-- ARACA YÜKLE
-- ============================================================
net.Receive("fob_vehicle_load", function(len, ply)
    local t   = ply:GetFobTeam()
    local res = net.ReadString()
    local amt = net.ReadUInt(16)
    if not t or not FOB_RESOURCES[res] then return end
    if not ply:InVehicle() then FOB_SYSTEM.notify(ply, "error", "Araçta değilsiniz.") return end

    local veh = ply:GetVehicle()
    if not IsValid(veh) then return end

    local isLogi = false
    for _, cls in ipairs(FOB_LOGISTICS_VEHICLES) do
        if veh:GetClass() == cls then isLogi = true break end
    end
    if not isLogi then FOB_SYSTEM.notify(ply, "error", "Bu araç lojistik aracı değil.") return end

    local maxV   = FOB_RESOURCES[res].maxVehicle
    if maxV == 0 then FOB_SYSTEM.notify(ply, "error", "Bu kaynak araçla taşınamaz.") return end

    local curV   = FOB_SYSTEM.getVehicleCarry(veh, res)
    local canLoad= math.min(amt, maxV - curV)
    if canLoad <= 0 then FOB_SYSTEM.notify(ply, "warning", "Araç deposu dolu.") return end

    local ok, miss = FOB_SYSTEM.spendResource(t, {[res] = canLoad})
    if not ok then
        FOB_SYSTEM.notify(ply, "error", "Yeterli " .. (FOB_RESOURCES[miss] or {}).displayName .. " yok.") return
    end
    FOB_SYSTEM.addVehicleCarry(veh, res, canLoad)
    FOB_SYSTEM.notify(ply, "success", string.format("%d %s araca yüklendi.", canLoad, FOB_RESOURCES[res].displayName))
end)

-- ============================================================
-- UPGRADE
-- ============================================================
net.Receive("fob_upgrade", function(len, ply)
    local t      = ply:GetFobTeam()
    local fobIdx = net.ReadUInt(16)
    if not t then return end

    local fob = ents.GetByIndex(fobIdx)
    if not IsValid(fob) or fob:GetClass() ~= "fob_base" then return end
    if not ply:IsInFobTeam(fob) then return end
    if ply:GetPos():Distance(fob:GetPos()) > FOB_CONFIG.transferRadius then return end

    local nextLevel = fob:GetFobLevel() + 1
    local lvlData   = FOB_LEVELS[nextLevel]
    if not lvlData then FOB_SYSTEM.notify(ply, "warning", "Maksimum seviyede.") return end

    local ok, miss = FOB_SYSTEM.spendResource(t, lvlData.upgradeRequired or {})
    if not ok then
        FOB_SYSTEM.notify(ply, "error", "Upgrade için yeterli " .. (FOB_RESOURCES[miss] or {}).displayName .. " yok.") return
    end

    fob:SetNWInt("fob_level", nextLevel)
    fob:SetNWInt("fob_maxhp", lvlData.maxHealth)
    fob:SetNWInt("fob_radius", lvlData.areaRadius)
    FOB_SYSTEM.notifyTeam(t, "success", string.format("'%s' FOB'u %s seviyesine yükseltildi!", fob:GetFobName(), lvlData.name))
    FOB_SYSTEM.syncFOBList()
end)

-- ============================================================
-- TAMİR
-- ============================================================
net.Receive("fob_repair", function(len, ply)
    local t      = ply:GetFobTeam()
    local fobIdx = net.ReadUInt(16)
    if not t then return end

    local fob = ents.GetByIndex(fobIdx)
    if not IsValid(fob) or fob:GetClass() ~= "fob_base" then return end
    if not ply:IsInFobTeam(fob) then return end
    if ply:GetPos():Distance(fob:GetPos()) > FOB_CONFIG.transferRadius then return end

    local maxHP = fob:GetFobMaxHealth()
    local curHP = fob:GetFobHealth()
    if curHP >= maxHP then FOB_SYSTEM.notify(ply, "warning", "FOB zaten tam sağlıkta.") return end

    local ok, miss = FOB_SYSTEM.spendResource(t, FOB_COSTS.fob_repair_per_100hp)
    if not ok then
        FOB_SYSTEM.notify(ply, "error", "Tamir için yeterli " .. (FOB_RESOURCES[miss] or {}).displayName .. " yok.") return
    end

    local newHP = math.min(curHP + 100, maxHP)
    fob:SetNWInt("fob_hp", newHP)
    FOB_SYSTEM.notify(ply, "success", string.format("FOB %d HP tamir edildi.", newHP - curHP))
end)
