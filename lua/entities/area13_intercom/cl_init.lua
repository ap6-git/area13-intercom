include("shared.lua")

local colors = {
    bg = Color(0,0,0,150),
    primary = Color(67,133,255),
    text = Color(255,255,255),
    active = Color(255,129,129),
    inactive = Color(197,237,255)
}

function ENT:Draw()
    --self:DrawModel()

    if self:GetNWBool("BeingUsed") then
        self:SetColor(Color(255,0,0))
    else
        self:SetColor(Color(0,255,0))
    end

    local right = self:GetAngles():Right()
    local up = self:GetAngles():Up()
    cam.Start3D2D(self:GetPos() + up * 6, self:GetAngles(), 0.05)
        draw.RoundedBox(0, -100, -50, 200, 100, colors.bg)
        draw.RoundedBox(0, -100, -50, 200, 3, colors.primary)
        draw.RoundedBox(0, -100, 47, 200, 3, colors.primary)
        draw.RoundedBox(0, -100, -50, 3, 100, colors.primary)
        draw.RoundedBox(0, 100, -50, 3, 100, colors.primary)

        draw.DrawText("INTERCOM", "DermaLarge", 0, -44, colors.primary, TEXT_ALIGN_CENTER)
        draw.DrawText("> "..string.upper(self:GetLocation()).." //", "DermaDefault", 66, -18, colors.text, TEXT_ALIGN_RIGHT)

        if self:GetNWBool("BeingUsed") then
            draw.DrawText("> TRANSMITTING VOICE <", "DermaDefault", 0, 10, colors.active, TEXT_ALIGN_CENTER)
        else
            draw.DrawText("[ READY TO TRANSMIT ]", "DermaDefault", 0, 10, colors.inactive, TEXT_ALIGN_CENTER)
        end
        
    cam.End3D2D()
end


function ENT:PlayTone(opening)
    local tone = "a13_intercom/outro.wav"

    if opening then
        tone = "a13_intercom/intro.wav"
    end

    local region = A13.Intercom.VoiceRegions[self:GetLocation()]
    local positions = region and region.Positions or A13.Intercom.PlayPositions

    if !istable(positions) or #positions == 0 then return end

    local ply = LocalPlayer()
    if !IsValid(ply) then return end

    local listenerPosition = ply:EyePos()
    local nearestPosition
    local nearestDistance = math.huge

    for _, vec in ipairs(positions) do
        if !isvector(vec) then continue end

        local distance = listenerPosition:DistToSqr(vec)

        if distance < nearestDistance then
            nearestPosition = vec
            nearestDistance = distance
        end
    end

    if !nearestPosition then return end

    sound.PlayFile("sound/" .. tone, "3d mono noplay", function(channel, errorID, errorName)
        if !IsValid(channel) then
            ErrorNoHalt(("[A13 Intercom] Failed to load tone %s: %s (%s)\n"):format(tone, tostring(errorName), tostring(errorID)))
            return
        end

        if !IsValid(self) then
            channel:Stop()
            return
        end

        local listener = LocalPlayer()

        if !IsValid(listener) then
            channel:Stop()
            return
        end

        channel:Set3DFadeDistance(100, 1000)
        channel:SetPos(nearestPosition)
        channel:SetVolume(40)
        channel:Play()

        local entry = {
            channel = channel,
            positions = positions,
            position = nearestPosition,
            speakerIndex = nil,
            transitionFrom = nil,
            transitionTo = nil,
            transitionStart = nil,
            audible = true
        }

        for i, vec in ipairs(positions) do
            if vec == nearestPosition then
                entry.speakerIndex = i
                break
            end
        end

        A13.Intercom.ActiveChannels[#A13.Intercom.ActiveChannels + 1] = entry
    end)
end

function ENT:BroadcastStatusChanged(_, __, status)
    self:PlayTone(status)
end
