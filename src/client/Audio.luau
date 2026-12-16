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
voice.Volume = 1
function Audio.has(key)
    return clips[key] ~= nil
end
local generation = 0
local activePriority = 0
local musicLevels = {}
local function duckMusic(enabled)
    local tween = game:GetService("TweenService")
    if enabled then
        if next(musicLevels) == nil then
            for _, item in service:GetDescendants() do
                if item:IsA("SoundGroup") and string.find(string.lower(item.Name), "music", 1, true) then
                    musicLevels[item] = item.Volume
                elseif item:IsA("Sound") and (item.Name == "BackgroundMusic" or item.Name == "Music") then
                    musicLevels[item] = item.Volume
                end
            end
        end
        for item, volume in musicLevels do
            tween:Create(item, TweenInfo.new(.2), {Volume = volume * .3}):Play()
        end
    else
        for item, volume in musicLevels do
            if item.Parent then tween:Create(item, TweenInfo.new(.25), {Volume = volume}):Play() end
        end
        table.clear(musicLevels)
    end
end
function Audio.sequence(keys, priority)
    priority = priority or 1
    if generation > 0 and priority < activePriority then return false end
    generation += 1
    local request = generation
    activePriority = priority
    voice:Stop()
    duckMusic(true)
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
        if request == generation then
            activePriority = 0
            duckMusic(false)
        end
    end)
    return true
end
function Audio.play(key, priority)
    if not key then
        generation += 1
        activePriority = 0
        voice:Stop()
        duckMusic(false)
        return true
    end
    return Audio.sequence({key}, priority)
end
function Audio.feedback(win)
    cue.Volume = Audio.effects
    cue.PlaybackSpeed = if win then 1.55 else 1.1
    cue:Play()
end
return Audio
