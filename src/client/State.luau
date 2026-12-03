--!strict
-- The latest player state from the server, and a signal when it changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)

type State = Types.State

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local changedEvent = Instance.new("BindableEvent")

local State = {
	current = nil :: State?,
	Changed = changedEvent.Event,
}

local function set(state: State?)
	if state then
		State.current = state
		changedEvent:Fire(state)
	end
end

(remotes:WaitForChild("StateChanged") :: RemoteEvent).OnClientEvent:Connect(set)

task.spawn(function()
	-- The server may not have loaded our data yet; StateChanged covers that case.
	set((remotes:WaitForChild("GetState") :: RemoteFunction):InvokeServer())
end)

-- Calls fn now (if there is a state) and on every change.
function State.observe(fn: (State) -> ())
	if State.current then
		fn(State.current)
	end
	State.Changed:Connect(fn)
end

return State
