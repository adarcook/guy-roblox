local service = game:GetService("SoundService")
local Audio = {effects=.5}
local clips = require(script.Parent:WaitForChild("Voices"))
local function sound(path)
    local s = Instance.new("Sound")
    s.SoundId = path
    s.Parent = service
    return s
end
local voice = sound("")
local cue = sound("rbxasset://sounds/action_jump.mp3")
function Audio.has(key)
    return clips[key] ~= nil
end
function Audio.play(key)
    voice:Stop()
    if clips[key] then
        voice.SoundId = "rbxassetid://"..clips[key]
        voice:Play()
    end
end
function Audio.feedback(win)
    cue.Volume = Audio.effects
    cue.PlaybackSpeed = if win then 1.55 else 1.1
    cue:Play()
end
return Audio
