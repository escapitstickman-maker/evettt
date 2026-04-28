-- FOB Lojistik Sistemi - Autorun
-- Dış bağımlılık yok: sadece net, vgui, derma, surface, draw

local BASE = "addons/fob/"

local function sh(f)  -- shared: AddCSLuaFile + include
    if SERVER then AddCSLuaFile(BASE..f) end
    include(BASE..f)
end
local function sv(f)  -- server only
    if SERVER then include(BASE..f) end
end
local function cl(f)  -- AddCSLuaFile + client include
    if SERVER then AddCSLuaFile(BASE..f) end
    if CLIENT then include(BASE..f) end
end

sh("sh_config.lua")
sh("sh_init.lua")

sv("server/sv_main.lua")
sv("server/sv_network.lua")

cl("client/cl_network.lua")
cl("client/cl_hud.lua")
cl("client/gui/cl_fob_panel.lua")
cl("client/gui/cl_resource_panel.lua")
cl("client/gui/cl_logistics_panel.lua")
