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
local generation = 0
function Audio.sequence(keys)
    generation += 1
    local request = generation
    voice:Stop()
    task.spawn(function()
        for _, key in keys do
            if request ~= generation then return end
            if not clips[key] then
                warn("Narration asset missing for event: " .. tostring(key))
                continue
            end
            voice.SoundId = "rbxassetid://"..clips[key]
            print("Narration loading", key, voice.SoundId)
            local deadline = os.clock() + 8
            while request == generation and not voice.IsLoaded and os.clock() < deadline do task.wait(.1) end
            if request ~= generation then return end
            if not voice.IsLoaded then
                warn("Narration load timeout (asset missing, unavailable or unauthorized)", key, voice.SoundId)
                continue
            end
            print("Narration playback requested", key, voice.SoundId)
            voice:Play()
            deadline = os.clock() + math.max(voice.TimeLength + 2, 3)
            task.wait(.1)
            print("Narration playing state", key, voice.IsPlaying)
            while request == generation and voice.IsPlaying and os.clock() < deadline do task.wait(.1) end
            if request == generation and voice.IsPlaying then
                voice:Stop()
                warn("Narration playback timeout", key)
            end
        end
    end)
end
function Audio.play(key)
    Audio.sequence({key})
end
function Audio.feedback(win)
    cue.Volume = Audio.effects
    cue.PlaybackSpeed = if win then 1.55 else 1.1
    cue:Play()
end
return Audio
