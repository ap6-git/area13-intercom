AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
include("shared.lua")

function ENT:Initialize()
    self:SetModel("models/hunter/blocks/cube025x025x025.mdl")
    self:SetMaterial("models/debug/debugwhite")

    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_VPHYSICS)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:EnableMotion(false)
    end

    self:SetUseType(SIMPLE_USE)

    self:SetNWBool("BeingUsed", self:GetBeingUsed())
    self:SetNWEntity("Broadcaster", self:GetBroadcaster())

    self.NextUse = 0
end

function ENT:Use(activator, caller)
    if CurTime() < self.NextUse then return end
    self.NextUse = CurTime() + 1

    if !IsValid(activator) then return end

    if self:GetBeingUsed() then 
        if self:GetBroadcaster() == activator then
            self:ClearBroadcaster()
        end

        return 
    end

    self:StartBroadcast(activator)
end

function ENT:Think()
    if !self:GetBeingUsed() then return end
    if !IsValid(self:GetBroadcaster()) then
        self:ClearBroadcaster()
        return
    end

    if self:GetHost() == self then
        if self:GetPos():Distance2DSqr(self:GetBroadcaster():GetPos()) >= 30000 then
            self:ClearBroadcaster()
        end
    end
end

function ENT:StartBroadcast(ply)
    if pcmstream != nil then
        pcmstream.SetEffect(ply, 'gain', 5)
        pcmstream.SetEffect(ply, 'desample', 1.7)
        pcmstream.SetEffect(ply, 'bitcrush', 2)
        pcmstream.SetEffect(ply, 'highpass', 1500)
        pcmstream.SetEffect(ply, 'lowpass', 10000)
    end

    self:SetBroadcaster(ply)
    self:SetBeingUsed(true)
    self:SetBroadcastStatus(true)
end

function ENT:ClearBroadcaster()
    if IsValid(self:GetBroadcaster()) and pcmstream != nil then
        pcmstream.ClearEffects(self:GetBroadcaster())
        A13.Intercom.TalkingPlayers[self:GetBroadcaster()] = nil
    end

    self:SetBeingUsed(false)
    self:SetBroadcaster(NULL)
    self:SetBroadcastStatus(false)
end

function ENT:GetHost()
    return A13.Intercom.VoiceRegions[self:GetLocation()].Host
end

function ENT:SetBroadcaster(ply)
    if IsValid(ply) then
        A13.Intercom.VoiceRegions[self:GetLocation()].Host = self
        A13.Intercom.TalkingPlayers[ply] = self:GetLocation()
    else
        A13.Intercom.TalkingPlayers[ply] = nil
    end 

    A13.Intercom.VoiceRegions[self:GetLocation()].Broadcaster = ply
    self:SetNWEntity("Broadcaster", ply)
end

function ENT:GetBroadcaster()
    return A13.Intercom.VoiceRegions[self:GetLocation()].Broadcaster
end

function ENT:SetBeingUsed(used)
    A13.Intercom.VoiceRegions[self:GetLocation()].Available = !used
    self:SetNWBool("BeingUsed", used)
end

function ENT:GetBeingUsed()
    return !A13.Intercom.VoiceRegions[self:GetLocation()].Available
end