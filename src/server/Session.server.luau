local Players = game:GetService("Players")
Players.CharacterAutoLoads = false -- Individual camera stages, no shared avatar collisions.
local shared = game:GetService("ReplicatedStorage")
local Game = require(shared:WaitForChild("Game"))
local Progress = require(shared:WaitForChild("Progress"))
local store = if game.GameId ~= 0 then game:GetService("DataStoreService"):GetDataStore("GuyCollection_v1") else nil
local sessions = {}

local function save(p, session)
    if not store or session.saving or not session.dirty then return end
    session.saving = true
    local snapshot = table.clone(session.state.bag)
    local ok = pcall(function()
        store:UpdateAsync(tostring(p.UserId),function(old)
            return Progress.merge(old,snapshot)
        end)
    end)
    session.saving = false
    if ok then
        session.dirty = false
        for id in session.state.bag do
            if not snapshot[id] then session.dirty = true end
        end
        session.state.offline = session.loadFailed
    else
        session.state.offline = true
        warn("Guy collection write failed")
    end
end

local function join(p)
    if sessions[p] then return end
    local session = {}
    sessions[p] = session
    local ok, data = pcall(function() return store:GetAsync(tostring(p.UserId)) end)
    session.state = Game.new(if ok and type(data) == "table" then data else {})
    session.loadFailed = not ok
    session.state.offline = not ok
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do task.spawn(join,p) end

local rpc = Instance.new("RemoteFunction")
rpc.Name = "Adventure"
rpc.OnServerInvoke = function(p, round, verb, value)
    local session = sessions[p]
    if not session or not session.state then return nil end
    local s = session.state
    if verb == "sync" then return s end
    if os.clock() < (session.next or 0) then return s,"busy" end
    session.next = os.clock()+0.09
    local result = Game.step(s,round,verb,value)
    if result == "reward" then
        session.dirty = true
        task.defer(save,p,session)
    end
    return s,result
end
rpc.Parent = shared

task.spawn(function()
    while task.wait(30) do
        for p, session in sessions do task.spawn(save,p,session) end
    end
end)
local function leave(p)
    local session = sessions[p]
    if not session or session.closing then return end
    session.closing = true
    while session.saving do task.wait() end
    save(p,session)
    sessions[p] = nil
end
Players.PlayerRemoving:Connect(leave)
game:BindToClose(function()
    for p in sessions do task.spawn(leave,p) end
    while next(sessions) do task.wait() end
end)


