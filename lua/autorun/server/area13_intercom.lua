if !SERVER then return end

-- Do not touch the below section, these are not config settings.
A13 = A13 or {}
A13.Intercom = A13.Intercom or {}
A13.Intercom.PlayPositions = A13.Intercom.PlayPositions or {}
A13.Intercom.VoiceEnabled = false
A13.Intercom.VoiceChunkDuration = 0.25
A13.Intercom.VoiceModule = nil
A13.Intercom.TalkingPlayers = A13.Intercom.TalkingPlayers or {}
local mapIsA13 = true

util.AddNetworkString("A13_Intercom_PlaySound")
util.AddNetworkString("A13_Intercom_SendPositions")
util.AddNetworkString("A13_Intercom_PCMStream")

-- Okay go ahead and get your grubby hands all over stuff now

-- The minimum and maximum time between intercom announcements, in seconds
A13.Intercom.TimeMin = 60
A13.Intercom.TimeMax = 230

-- The below are weights for the intercom sounds, when the intercom primes a new voice line, it'll select from this list. Feel free to add new ones!
-- If a line plays too much or not enough, adjust it's weight accordingly :)
A13.Intercom.Lines = {
    ['containment_1.wav'] = 1,
    ['containment_2.wav'] = 1,
    ['engineer_1.wav'] = 1,
    ['engineer_2.wav'] = 1,
    ['general_1.wav'] = 1,
    ['general_2.wav'] = 1,
    ['general_3.wav'] = 1,
    ['general_4.wav'] = 1,
    ['general_welcome.wav'] = 1,
    ['medical_1.wav'] = 1,
    ['personnel_1.wav'] = 1,
    ['personnel_2.wav'] = 1,
    ['research_1.wav'] = 1,
    ['research_2.wav'] = 1,
    ['security_1.wav'] = 1,
    ['security_2.wav'] = 1,
    ['security_3.wav'] = 1,
    ['easter-egg.wav'] = 0.001,
}

-- These are the entities that the intercom will play from
A13.Intercom.EntNames = {
    ["alarm_sprite"] = true,
    ["alarm_sprite_076"] = true,
    ["alarm_sprite_decon1"] = true,
    ["alarm_sprite_ez"] = true,
    ["alarm_sprite_facility"] = true,
    ["alarm_sprite_hcz"] = true,
    ["alarm_sprite_lab"] = true
}

A13.Intercom.VoiceRegions = {
    ['D-Block'] = {
        Available = true,
        Broadcaster = NULL,
        Host = NULL,
        Positions = {
            Vector(1574.994141, -5481.074707, -6870.584473),
            Vector(1601.609741, -4914.653809, -6875.021973),
            Vector(2843.968750, -7185.390137, -6578.208008),
            Vector(1623.994141, -7402.196777, -6849.772949),
            Vector(543.656860, -5589.604980, -6707.650879),
            Vector(-512.994141, -5908.935059, -6816.623535),
            Vector(-512.994141, -5691.650391, -6816.473633),
            Vector(403.581055, -7546.005859, -6791.392090),
            Vector(-237.318512, -4900.575684, -6730.320801),
            Vector(1922.455444, -5117.069336, -6705.141113),
            Vector(336.566040, -4715.685547, -6689.092773),
            Vector(1950.994141, -4572.787109, -6685.145996),
            Vector(1208.994141, -5421.855957, -6749.937012),
            Vector(1371.352173, -6425.808105, -6606.468750)
        }
    },

    ['Facility'] = {
        Available = true,
        Broadcaster = NULL,
        Host = NULL,
        Positions = nil -- Set to nil it'll use playpositions, which will use all speakers on the map that the normal intercom lines do
    }
}

A13.Intercom.EntLocations = {
    {Vector(722.531250, -5549.062500, -6798.343750), Angle(0, 180, 45), "D-Block"},
    {Vector(-208.875000, -5140.406250, -6799.656250), Angle(0, 180, 45), "D-Block"},
    {Vector(-1121.562500, -4123.000000, -6798.687500), Angle(0, 0, 45), "Facility"},
    {Vector(3356.593750, -644.343750, -7065.343750), Angle(0, -90, 45), "Facility"},
}

-- Selects a voice line from A13.Intercom.Lines, returns the filename of the selected line.
function A13.Intercom.ChooseVL()
    local totalWeight = 0

    for _, weight in pairs(A13.Intercom.Lines) do
        if isnumber(weight) and weight > 0 then
            totalWeight = totalWeight + weight
        end
    end

    if totalWeight <= 0 then
        return nil
    end

    local randomWeight = math.Rand(0, totalWeight)
    local currentWeight = 0

    for line, weight in pairs(A13.Intercom.Lines) do
        if isnumber(weight) and weight > 0 then
            currentWeight = currentWeight + weight

            if randomWeight <= currentWeight then
                return line
            end
        end
    end
end

function A13.Intercom.FindPlayPositions()
    A13.Intercom.PlayPositions = {}

    for _, ent in ipairs(ents.GetAll()) do
        if !IsValid(ent) then continue end
        if ent.GetName == nil or ent.GetPos == nil then continue end
        if A13.Intercom.EntNames[ent:GetName()] != true then continue end

        table.insert(A13.Intercom.PlayPositions, ent:GetPos())
    end

    net.Start("A13_Intercom_SendPositions")
        net.WriteTable(A13.Intercom.PlayPositions)
    net.Broadcast()
end

function A13.Intercom.Run()
    A13.Intercom.FindPlayPositions()

    local snd = A13.Intercom.ChooseVL()

    if !snd then
        A13.Intercom.PlayPositions = {}
        return
    end

    net.Start("A13_Intercom_PlaySound")
        net.WriteString(snd)
    net.Broadcast()
end

function A13.Intercom.CreateTimer()
    timer.Remove("A13.Intercom")

    local delay = math.random(A13.Intercom.TimeMin, A13.Intercom.TimeMax)

    timer.Create("A13.Intercom", delay, 1, function()
        A13.Intercom.Run()
        A13.Intercom.CreateTimer()
    end)
end


function A13.Intercom.SpawnIntercoms()
    for _, data in ipairs(A13.Intercom.EntLocations) do
        local ent = ents.Create("area13_intercom")
        ent:SetPos(data[1])
        ent:SetAngles(data[2])
        ent:Spawn()
        ent:SetLocation(data[3])
    end
end

hook.Add("InitPostEntity", "A13.Intercom.IPE", function()
    if !string.find(game.GetMap(), "area13_v3", 1, true) then 
        mapIsA13 = false
        return 
    end

    A13.Intercom.FindPlayPositions()

    -- Initialize the optional voice module before starting the intercom systems.
    local binaryFound = false
    for _,binary in pairs(file.Find("bin/gmsv_pcmstream*.dll", "LUA")) do
        if binaryFound then continue end

        binaryFound = true
    end

    if binaryFound then
        require("pcmstream")
        print("[A13] Initialized PCMStream Module!")
        A13.Intercom.SpawnIntercoms()
    end
    
    -- Prerecorded announcements do not depend on gmsv_voice.
    A13.Intercom.CreateTimer()
end)

hook.Add("PostCleanupMap", "A13.Intercom.PCM", function()
    if !mapIsA13 then return end

    if pcmstream == nil then return end
    
    A13.Intercom.FindPlayPositions()
    A13.Intercom.SpawnIntercoms()
end)

hook.Add("PCMStream", "A13.Intercom.BroadcastPCM", function(ply, pcm, sampleRate)
    if !mapIsA13 then return end
    if !IsValid(ply) or !ply:IsPlayer() then return end
    if A13.Intercom.TalkingPlayers[ply] == nil then return end

    if !isstring(pcm) or #pcm == 0 then return end
    if !isnumber(sampleRate) or sampleRate <= 0 then return end

    local pcmLength = string.len(pcm)

    -- Keep the message below GMod's network message size limit.
    if pcmLength > 65534 then
        ErrorNoHalt(("[A13 Intercom] PCM chunk too large: %d bytes\n"):format(pcmLength))
        return
    end

    net.Start("A13_Intercom_PCMStream")
        net.WriteEntity(ply)
        net.WriteString(A13.Intercom.TalkingPlayers[ply])
        net.WriteUInt(math.floor(sampleRate), 32)
        net.WriteUInt(pcmLength, 16)
        net.WriteData(pcm, pcmLength)
    net.Broadcast()
end)

local load_queue = {}

hook.Add( "PlayerInitialSpawn", "A13_Intercom_PIS", function( ply )
    if !mapIsA13 then return end
	load_queue[ ply ] = true
end )

hook.Add( "StartCommand", "A13_Intercom_SC", function( ply, cmd )
    if !mapIsA13 then return end
	if load_queue[ ply ] and not cmd:IsForced() then
		load_queue[ ply ] = nil

		net.Start("A13_Intercom_SendPositions")
            net.WriteTable(A13.Intercom.PlayPositions)
        net.Send(ply)
	end
end )