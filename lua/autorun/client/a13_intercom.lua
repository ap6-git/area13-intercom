
if !CLIENT then return end

A13 = A13 or {}
A13.Intercom = A13.Intercom or {}
A13.Intercom.ActiveChannels = A13.Intercom.ActiveChannels or {}
A13.Intercom.ActiveVoiceRegion = nil
A13.Intercom.PlayPositions = A13.Intercom.PlayPositions or {}
A13.Intercom.ActiveVoicePositions = {}
A13.Intercom.ActiveVoiceSpeakerIndex = nil

A13.Intercom.VoiceRegions = {
    ['D-Block'] = {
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
        Positions = nil, -- Uses every position in PlayPositions
    }
}

local fadeStartDistance = 100
local cutoffDistance = 1000
local volume = 20 -- 2000%

local spatialUpdateInterval = 0.05
local speakerTransitionDuration = 0.3

-- Finds the closest valid speaker to a listener position.
local function findNearestSpeaker(positions, listenerPosition)
    if !istable(positions) or !isvector(listenerPosition) then return end

    local nearestPosition
    local nearestIndex
    local nearestDistance = math.huge

    for i, pos in ipairs(positions) do
        if !isvector(pos) then continue end

        local distance = listenerPosition:DistToSqr(pos)

        if distance < nearestDistance then
            nearestPosition = pos
            nearestIndex = i
            nearestDistance = distance
        end
    end

    if !nearestPosition then return end

    return nearestPosition, nearestIndex, math.sqrt(nearestDistance)
end

-- Updates the active voice speaker based on the local player's position.
function A13.Intercom.UpdateVoiceSpeaker(force)
    local ply = LocalPlayer()
    if !IsValid(ply) then return false end

    local position, index = findNearestSpeaker(A13.Intercom.ActiveVoicePositions, ply:EyePos())

    if !position then
        if A13.Intercom.ActiveVoiceSpeakerIndex != nil or force then
            A13.Intercom.ActiveVoiceSpeakerIndex = nil

            local panel = A13.Intercom.DebugHTML

            if IsValid(panel) and A13.Intercom.HTMLReady then
                panel:QueueJavascript("setActiveSpeaker(null);")
            end
        end

        return false
    end

    if !force and index == A13.Intercom.ActiveVoiceSpeakerIndex then
        return true
    end

    A13.Intercom.ActiveVoiceSpeakerIndex = index

    local panel = A13.Intercom.DebugHTML

    if !IsValid(panel) or !A13.Intercom.HTMLReady then return true end

    local speakerPosition = {
        x = position.x,
        y = position.y,
        z = position.z
    }

    panel:QueueJavascript(("setActiveSpeaker(%s, %.3f);"):format(
        util.TableToJSON(speakerPosition),
        speakerTransitionDuration
    ))

    return true
end

-- Updates the active voice region and its available speaker positions.
-- If Positions is nil, PlayPositions is used instead.
function A13.Intercom.SetVoiceRegion(location, force)
    local region = A13.Intercom.VoiceRegions[location]

    if !istable(region) then
        A13.Intercom.ActiveVoiceRegion = nil
        A13.Intercom.ActiveVoicePositions = {}
        A13.Intercom.ActiveVoiceSpeakerIndex = nil

        local panel = A13.Intercom.DebugHTML

        if IsValid(panel) and A13.Intercom.HTMLReady then
            panel:QueueJavascript("setActiveSpeaker(null);")
        end

        return false
    end

    if A13.Intercom.ActiveVoiceRegion == location and !force then
        return true
    end

    A13.Intercom.ActiveVoiceRegion = location

    local positions = region.Positions

    if positions == nil then
        positions = A13.Intercom.PlayPositions
    end

    if !istable(positions) then
        positions = {}
    end

    local validPositions = {}

    for _, pos in ipairs(positions) do
        if !isvector(pos) then continue end

        validPositions[#validPositions + 1] = pos
    end

    A13.Intercom.ActiveVoicePositions = validPositions
    A13.Intercom.ActiveVoiceSpeakerIndex = nil

    A13.Intercom.UpdateVoiceSpeaker(true)

    return true
end

-- Plays a static announcement from the speaker closest to the local player.
-- The channel smoothly follows the player as they move between speakers.
function A13.Intercom.PlaySound(snd)
    local path = "sound/a13_intercom/" .. snd
    local positions = table.Copy(A13.Intercom.PlayPositions)

    local ply = LocalPlayer()
    if !IsValid(ply) then return end

    local initialPosition = findNearestSpeaker(positions, ply:EyePos())

    if !initialPosition then
        print("[A13 Intercom] Cannot play announcement: no valid speaker positions.")
        return
    end

    sound.PlayFile(path, "3d mono noplay", function(channel, errorID, errorName)
        if !IsValid(channel) then
            ErrorNoHalt(("[A13 Intercom] Failed to load %s: %s (%s)\n"):format(snd, tostring(errorName), tostring(errorID)))
            return
        end

        local listener = LocalPlayer()
        if !IsValid(listener) then
            channel:Stop()
            return
        end

        local position, index = findNearestSpeaker(positions, listener:EyePos())

        if !position then
            channel:Stop()
            return
        end

        channel:SetPos(position)
        channel:Set3DFadeDistance(fadeStartDistance, cutoffDistance)

        local audible = listener:EyePos():DistToSqr(position) <= cutoffDistance ^ 2

        channel:SetVolume(audible and volume or 0)
        channel:Play()

        A13.Intercom.ActiveChannels[#A13.Intercom.ActiveChannels + 1] = {
            channel = channel,
            positions = positions,
            position = position,
            speakerIndex = index,
            transitionFrom = nil,
            transitionTo = nil,
            transitionStart = nil,
            audible = audible
        }
    end)
end

-- Creates or recreates the invisible DHTML audio engine.
function A13.Intercom.OpenSoundPanel()
    timer.Remove("A13.Intercom.SpatialUpdate")

    if IsValid(A13.Intercom.DebugHTML) then
        A13.Intercom.DebugHTML:Remove()
    end

    A13.Intercom.DebugHTML = nil
    A13.Intercom.HTMLReady = false

    local html = vgui.Create("DHTML")

    html:SetSize(1, 1)
    html:SetPos(-10000, -10000)
    html:SetVisible(true)
    html:SetMouseInputEnabled(false)
    html:SetKeyboardInputEnabled(false)
    html:SetAllowLua(false)

    A13.Intercom.DebugHTML = html

    html.OnDocumentReady = function(self, url)
        if !IsValid(self) then return end

        A13.Intercom.HTMLReady = true

        -- Restore the active speaker after initializing the audio engine.
        if A13.Intercom.ActiveVoiceRegion then
            A13.Intercom.SetVoiceRegion(A13.Intercom.ActiveVoiceRegion, true)
        else
            self:QueueJavascript("setActiveSpeaker(null);")
        end

        -- Continuously update the listener and nearest speaker.
        timer.Create("A13.Intercom.SpatialUpdate", spatialUpdateInterval, 0, function()
            local panel = A13.Intercom.DebugHTML

            if !IsValid(panel) or !A13.Intercom.HTMLReady then return end

            local ply = LocalPlayer()
            if !IsValid(ply) then return end

            A13.Intercom.UpdateVoiceSpeaker()

            local position = ply:EyePos()
            local angles = ply:EyeAngles()

            local forward = angles:Forward()
            local up = angles:Up()

            local data = {
                position = {
                    x = position.x,
                    y = position.y,
                    z = position.z
                },
                forward = {
                    x = forward.x,
                    y = forward.y,
                    z = forward.z
                },
                up = {
                    x = up.x,
                    y = up.y,
                    z = up.z
                }
            }

            panel:QueueJavascript(("updateListener(%s);"):format(util.TableToJSON(data)))
        end)
    end

    html:SetHTML([[
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">

    <style>
        html, body {
            margin: 0;
            padding: 0;
            background: transparent;
            overflow: hidden;
        }
    </style>
</head>

<body>

<script>
(function() {
    var AudioContextConstructor = window.AudioContext || window.webkitAudioContext;

    var audioContext = null;
    var processor = null;
    var masterGain = null;
    var compressor = null;

    var ringBuffer = null;
    var ringSize = 0;
    var ringRead = 0;
    var ringWrite = 0;
    var ringCount = 0;

    var prebufferDuration = 0.03;
    var maxBufferDuration = 0.25;

    var started = false;

    var activeSpatialSource = null;
    var incomingSpatialSource = null;
    var transitionTimer = null;
    var queuedSpeakerPosition = null;

    // Source units are approximately 0.0254 metres.
    var sourceUnitToMeters = 0.0254;

    function setParam(param, value) {
        if (!param || !audioContext) return;

        param.setTargetAtTime(value, audioContext.currentTime, 0.025);
    }

    function setNodePosition(node, x, y, z) {
        x *= sourceUnitToMeters;
        y *= sourceUnitToMeters;
        z *= sourceUnitToMeters;

        if (node.positionX && node.positionY && node.positionZ) {
            setParam(node.positionX, x);
            setParam(node.positionY, y);
            setParam(node.positionZ, z);
        } else if (node.setPosition) {
            node.setPosition(x, y, z);
        }
    }

    function initializeAudio() {
        if (!AudioContextConstructor) return;

        try {
            audioContext = new AudioContextConstructor({
                latencyHint: "interactive"
            });

            ringSize = audioContext.sampleRate * 2;
            ringBuffer = new Float32Array(ringSize);

            processor = audioContext.createScriptProcessor(512, 0, 1);

            processor.onaudioprocess = function(event) {
                var output = event.outputBuffer.getChannelData(0);
                var prebufferSamples = Math.floor(audioContext.sampleRate * prebufferDuration);

                if (!started && ringCount < prebufferSamples) {
                    output.fill(0);
                    return;
                }

                started = true;

                for (var i = 0; i < output.length; i++) {
                    if (ringCount > 0) {
                        output[i] = ringBuffer[ringRead];

                        ringRead = (ringRead + 1) % ringSize;
                        ringCount--;
                    } else {
                        output[i] = 0;
                        started = false;
                    }
                }
            };

            masterGain = audioContext.createGain();
            masterGain.gain.value = 1;

            compressor = audioContext.createDynamicsCompressor();
            compressor.threshold.value = -10;
            compressor.knee.value = 10;
            compressor.ratio.value = 8;
            compressor.attack.value = 0.003;
            compressor.release.value = 0.2;

            masterGain.connect(compressor);
            compressor.connect(audioContext.destination);

            if (audioContext.state === "suspended") {
                audioContext.resume();
            }
        } catch (error) {
            console.error("[A13 Intercom] Audio initialization failed:", error);
        }
    }

    function createSpatialSource(position) {
        var panner = audioContext.createPanner();
        var gain = audioContext.createGain();

        panner.panningModel = "HRTF";
        panner.distanceModel = "linear";
        panner.refDistance = 100 * sourceUnitToMeters;
        panner.maxDistance = 1000 * sourceUnitToMeters;
        panner.rolloffFactor = 1;

        panner.coneInnerAngle = 360;
        panner.coneOuterAngle = 360;

        setNodePosition(
            panner,
            position.x,
            position.z,
            -position.y
        );

        gain.gain.value = 1.5;

        processor.connect(panner);
        panner.connect(gain);
        gain.connect(masterGain);

        return {
            panner: panner,
            gain: gain,
            position: {
                x: position.x,
                y: position.y,
                z: position.z
            }
        };
    }

    function disconnectSpatialSource(source) {
        if (!source) return;

        try {
            processor.disconnect(source.panner);
        } catch (error) {
            // The connection may already be disconnected.
        }

        source.panner.disconnect();
        source.gain.disconnect();
    }

    function samePosition(a, b) {
        if (!a || !b) return false;

        return a.x === b.x && a.y === b.y && a.z === b.z;
    }

    function clearSpatialSources() {
        if (transitionTimer !== null) {
            clearTimeout(transitionTimer);
            transitionTimer = null;
        }

        disconnectSpatialSource(activeSpatialSource);

        if (incomingSpatialSource !== activeSpatialSource) {
            disconnectSpatialSource(incomingSpatialSource);
        }

        activeSpatialSource = null;
        incomingSpatialSource = null;
        queuedSpeakerPosition = null;
    }

    // Switches the stream to a new speaker using a short crossfade.
    // Normally there is one PannerNode. During a transition there are two.
    window.setActiveSpeaker = function(position, transitionDuration) {
        if (!audioContext || !processor || !masterGain) return;

        if (!position) {
            clearSpatialSources();
            return;
        }

        if (transitionTimer !== null) {
            queuedSpeakerPosition = position;
            return;
        }

        if (activeSpatialSource && samePosition(activeSpatialSource.position, position)) {
            return;
        }

        var nextSource = createSpatialSource(position);

        if (!activeSpatialSource) {
            nextSource.gain.gain.value = 1.5;
            activeSpatialSource = nextSource;
            return;
        }

        var duration = Math.max(0.05, Number(transitionDuration) || 0.3);
        var now = audioContext.currentTime;

        incomingSpatialSource = nextSource;

        nextSource.gain.gain.setValueAtTime(0, now);
        nextSource.gain.gain.linearRampToValueAtTime(1.5, now + duration);

        activeSpatialSource.gain.gain.cancelScheduledValues(now);
        activeSpatialSource.gain.gain.setValueAtTime(activeSpatialSource.gain.gain.value, now);
        activeSpatialSource.gain.gain.linearRampToValueAtTime(0, now + duration);

        transitionTimer = setTimeout(function() {
            disconnectSpatialSource(activeSpatialSource);

            activeSpatialSource = incomingSpatialSource;
            incomingSpatialSource = null;
            transitionTimer = null;

            if (audioContext.state === "suspended") {
                audioContext.resume();
            }

            var queuedPosition = queuedSpeakerPosition;
            queuedSpeakerPosition = null;

            if (queuedPosition && !samePosition(activeSpatialSource.position, queuedPosition)) {
                window.setActiveSpeaker(queuedPosition, duration);
            }
        }, duration * 1000 + 20);

        if (audioContext.state === "suspended") {
            audioContext.resume();
        }
    };

    // Updates the listener's position and orientation.
    window.updateListener = function(data) {
        if (!audioContext || !data) return;

        var listener = audioContext.listener;

        var position = data.position;
        var forward = data.forward;
        var up = data.up;

        if (listener.positionX && listener.positionY && listener.positionZ) {
            setParam(listener.positionX, position.x * sourceUnitToMeters);
            setParam(listener.positionY, position.z * sourceUnitToMeters);
            setParam(listener.positionZ, -position.y * sourceUnitToMeters);
        } else if (listener.setPosition) {
            listener.setPosition(
                position.x * sourceUnitToMeters,
                position.z * sourceUnitToMeters,
                -position.y * sourceUnitToMeters
            );
        }

        if (listener.forwardX && listener.upX) {
            setParam(listener.forwardX, forward.x);
            setParam(listener.forwardY, forward.z);
            setParam(listener.forwardZ, -forward.y);

            setParam(listener.upX, up.x);
            setParam(listener.upY, up.z);
            setParam(listener.upZ, -up.y);
        } else if (listener.setOrientation) {
            listener.setOrientation(
                forward.x,
                forward.z,
                -forward.y,
                up.x,
                up.z,
                -up.y
            );
        }
    };

    // Keeps the audio buffer bounded.
    function writeSamples(samples) {
        if (!ringBuffer) return;

        var maximumSamples = Math.floor(audioContext.sampleRate * maxBufferDuration);

        if (samples.length > maximumSamples) {
            samples = samples.subarray(samples.length - maximumSamples);
        }

        var overflow = ringCount + samples.length - maximumSamples;

        if (overflow > 0) {
            ringRead = (ringRead + overflow) % ringSize;
            ringCount -= overflow;
        }

        for (var i = 0; i < samples.length; i++) {
            ringBuffer[ringWrite] = samples[i];

            ringWrite = (ringWrite + 1) % ringSize;
            ringCount++;
        }
    }

    // Receives Base64 PCM from Lua and writes it into the audio stream.
    window.pushPCM = function(encodedPCM, inputRate) {
        if (!audioContext || !ringBuffer) return;
        if (!encodedPCM || inputRate <= 0) return;

        try {
            var binary = atob(encodedPCM);
            var inputCount = Math.floor(binary.length / 2);

            if (inputCount <= 0) return;

            var input = new Float32Array(inputCount);

            // Decode signed 16-bit little-endian PCM.
            for (var i = 0; i < inputCount; i++) {
                var low = binary.charCodeAt(i * 2);
                var high = binary.charCodeAt(i * 2 + 1);

                var sample = low | (high << 8);

                if (sample >= 32768) {
                    sample -= 65536;
                }

                input[i] = sample / 32768;
            }

            // Resample to the output device's sample rate.
            var outputRate = audioContext.sampleRate;
            var outputCount = Math.floor(inputCount * outputRate / inputRate);
            var output = new Float32Array(outputCount);

            for (var i = 0; i < outputCount; i++) {
                var sourcePosition = i * inputRate / outputRate;
                var sourceIndex = Math.floor(sourcePosition);
                var fraction = sourcePosition - sourceIndex;

                var sampleA = input[sourceIndex] || 0;
                var sampleB = input[Math.min(sourceIndex + 1, inputCount - 1)] || sampleA;

                output[i] = sampleA + (sampleB - sampleA) * fraction;
            }

            writeSamples(output);
        } catch (error) {
            console.error("[A13 Intercom] Failed to process PCM:", error);
        }
    };

    initializeAudio();

})();
</script>

</body>
</html>
]])
end

hook.Add("Think", "A13.Intercom.AudioDistance", function()
    if #A13.Intercom.ActiveChannels == 0 then return end

    local ply = LocalPlayer()
    if !IsValid(ply) then return end

    local listenerPosition = ply:EyePos()
    local cutoffSqr = cutoffDistance ^ 2
    local currentTime = CurTime()

    for i = #A13.Intercom.ActiveChannels, 1, -1 do
        local entry = A13.Intercom.ActiveChannels[i]
        local channel = entry.channel

        if !IsValid(channel) then
            table.remove(A13.Intercom.ActiveChannels, i)
            continue
        end

        local length = channel:GetLength()

        if length > 0 and channel:GetTime() >= length then
            channel:Stop()
            table.remove(A13.Intercom.ActiveChannels, i)
            continue
        end

        -- Find the closest speaker to the listener.
        local nearestPosition, nearestIndex = findNearestSpeaker(entry.positions, listenerPosition)

        -- Begin a smooth transition when the nearest speaker changes.
        if nearestPosition and nearestIndex != entry.speakerIndex then
            entry.transitionFrom = entry.position
            entry.transitionTo = nearestPosition
            entry.transitionStart = currentTime
            entry.speakerIndex = nearestIndex
        end

        -- Interpolate the sound position between the old and new speakers.
        if entry.transitionTo then
            local fraction = math.Clamp(
                (currentTime - entry.transitionStart) / speakerTransitionDuration,
                0,
                1
            )

            entry.position = LerpVector(
                fraction,
                entry.transitionFrom,
                entry.transitionTo
            )

            if fraction >= 1 then
                entry.position = entry.transitionTo
                entry.transitionFrom = nil
                entry.transitionTo = nil
                entry.transitionStart = nil
            end
        end

        channel:SetPos(entry.position)

        local audible = listenerPosition:DistToSqr(entry.position) <= cutoffSqr

        if audible != entry.audible then
            channel:SetVolume(audible and volume or 0)
            entry.audible = audible
        end
    end
end)

hook.Add("InitPostEntity", "A13.Intercom.IPE", function()
    A13.Intercom.OpenSoundPanel()
end)

net.Receive("A13_Intercom_SendPositions", function()
    local positions = net.ReadTable()

    A13.Intercom.PlayPositions = istable(positions) and positions or {}

    -- Refresh the active layout if this region uses facility-wide positions.
    local region = A13.Intercom.VoiceRegions[A13.Intercom.ActiveVoiceRegion or ""]

    if region and region.Positions == nil then
        A13.Intercom.SetVoiceRegion(A13.Intercom.ActiveVoiceRegion, true)
    end
end)

net.Receive("A13_Intercom_PlaySound", function()
    local snd = net.ReadString()
    A13.Intercom.PlaySound(snd)
end)

-- Receives decoded PCM from the server and forwards it to DHTML.
net.Receive("A13_Intercom_PCMStream", function()
    local ply = net.ReadEntity()
    local location = net.ReadString()
    local sampleRate = net.ReadUInt(32)
    local pcmLength = net.ReadUInt(16)
    local pcm = net.ReadData(pcmLength)

    if !isstring(pcm) or #pcm != pcmLength then return end
    if !IsValid(ply) or !ply:IsPlayer() then return end
    if sampleRate < 1000 or sampleRate > 192000 then return end

    -- Switch speaker regions when the server changes locations.
    if !A13.Intercom.SetVoiceRegion(location) then return end

    local panel = A13.Intercom.DebugHTML

    if !IsValid(panel) or !A13.Intercom.HTMLReady then return end

    local encodedPCM = util.Base64Encode(pcm, true)

    panel:QueueJavascript(("pushPCM('%s', %d);"):format(encodedPCM, sampleRate))
end)
