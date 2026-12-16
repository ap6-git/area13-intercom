AddCSLuaFile()

ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.PrintName = "[A13] Intercom"
ENT.Category = "Other"
ENT.Spawnable = true

function ENT:SetupDataTables()
    self:NetworkVar( "String", 0, "Location" )
    self:NetworkVar("Bool",0,"BroadcastStatus")
    
	if SERVER then
		self:SetLocation("D-Block")
	end

    if CLIENT then
        self:NetworkVarNotify( "BroadcastStatus", self.BroadcastStatusChanged )
    end
end