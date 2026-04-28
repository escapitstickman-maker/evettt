-- fob_base Entity - Shared
ENT.Type          = "anim"
ENT.Base          = "base_gmodentity"
ENT.PrintName     = "FOB Base"
ENT.Spawnable     = false
ENT.AdminSpawnable= true

if SERVER then
    function ENT:Initialize()
        self:SetModel("models/props_combine/combine_fence01b.mdl")
        self:SetSolid(SOLID_VPHYSICS)
        self:SetUseType(SIMPLE_USE)
        self:SetNWInt("fob_team",  1)
        self:SetNWString("fob_name", "FOB Alpha")
        self:SetNWInt("fob_hp",    FOB_CONFIG.fobMaxHealth)
        self:SetNWInt("fob_maxhp", FOB_CONFIG.fobMaxHealth)
        self:SetNWInt("fob_level", 1)
        self:SetNWBool("fob_capturing", false)
        self:SetNWInt("fob_capval", 0)
        self:SetNWInt("fob_capturer", 0)
        self:SetNWInt("fob_radius", 1500)

        for res in pairs(FOB_RESOURCES) do
            self:SetNWInt("fob_res_"..res, 0)
        end

        timer.Create("fob_area_"..self:EntIndex(), 1, 0, function()
            if IsValid(self) then self:CheckCapture() end
        end)
    end

    function ENT:AddFobResource(res, amount)
        local maxFOB = (FOB_RESOURCES[res] or {}).maxFOB or 2000
        local cur    = self:GetNWInt("fob_res_"..res, 0)
        self:SetNWInt("fob_res_"..res, math.Clamp(cur+amount, 0, maxFOB))
    end

    function ENT:CheckCapture()
        local friends, enemies = FOB_SYSTEM.getPlayersNear(self)

        if #enemies >= FOB_CONFIG.captureAttackers and #friends == 0 then
            if not self:GetNWBool("fob_capturing", false) then
                self:SetNWBool("fob_capturing", true)
                self:SetNWInt("fob_capturer", enemies[1]:GetFobTeam() or 0)
            end
            local newVal = math.min(self:GetNWInt("fob_capval",0)+10, 1000)
            self:SetNWInt("fob_capval", newVal)
            if newVal >= 1000 then self:OnCaptured(enemies[1]:GetFobTeam()) end
        elseif #friends > 0 then
            local v = math.max(0, self:GetNWInt("fob_capval",0)-5)
            self:SetNWInt("fob_capval", v)
            if v == 0 then
                self:SetNWBool("fob_capturing", false)
                self:SetNWInt("fob_capturer", 0)
            end
        end
    end

    function ENT:OnCaptured(newTeam)
        local oldTeam = self:GetNWInt("fob_team", 0)
        self:SetNWInt("fob_team", newTeam)
        self:SetNWInt("fob_capval", 0)
        self:SetNWBool("fob_capturing", false)
        self:SetNWInt("fob_capturer", 0)

        for res in pairs(FOB_RESOURCES) do
            local cur = self:GetNWInt("fob_res_"..res, 0)
            if cur > 0 then
                FOB_SYSTEM.addResource(newTeam, res, math.floor(cur*0.5))
                self:SetNWInt("fob_res_"..res, 0)
            end
        end

        local teamName = (FOB_TEAMS[newTeam] or {}).name or "?"
        net.Start("fob_captured")
            net.WriteUInt(self:EntIndex(), 16)
            net.WriteUInt(newTeam, 4)
            net.WriteString(self:GetNWString("fob_name","FOB"))
        net.Broadcast()
        FOB_SYSTEM.syncFOBList()
    end

    function ENT:Use(activator)
        if not IsValid(activator) or not activator:IsPlayer() then return end
        net.Start("fob_open_panel_direct")
        net.Send(activator)
    end

    function ENT:OnRemove()
        timer.Remove("fob_area_"..self:EntIndex())
        local t = self:GetNWInt("fob_team", 0)
        if t > 0 then
            for res in pairs(FOB_RESOURCES) do
                local cur = self:GetNWInt("fob_res_"..res, 0)
                if cur > 0 then FOB_SYSTEM.addResource(t, res, cur) end
            end
        end
    end
end

if CLIENT then
    function ENT:Draw()
        self:DrawModel()
    end
end
