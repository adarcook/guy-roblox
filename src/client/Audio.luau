local service = game:GetService("SoundService")
local Audio = {music=.12, effects=.5}
local clips = require(script.Parent:WaitForChild("Voices"))
local function sound(path)
    local s = Instance.new("Sound")
    s.SoundId = path
    s.Parent = service
    return s
end
local voice = sound("")
local notes = {}
for i=1,5 do notes[i] = sound("rbxasset://sounds/volume_slider.ogg") end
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
task.spawn(function()
    local melody = {0,4,7,12,9,7,4,2,0,4,9,7,4,2,0,-5}
    while true do
        for i,n in melody do
            local s = notes[i%5+1]
            s.Volume = Audio.music
            s.PlaybackSpeed = .8*2^(n/12)
            if Audio.music>0 then s:Play() end
            task.wait(if i%4==0 then 2.1 else .78)
        end
    end
end)
return Audio
