--!strict
-- Day numbers (whole days since 1970 in UTC) for daily rewards and quests.
-- Uses the server's clock on both sides so client and server agree.
local Workspace = game:GetService("Workspace")

local Day = {}

function Day.now(): number
	return Workspace:GetServerTimeNow()
end

function Day.today(): number
	return math.floor(Day.now() / 86400)
end

-- Seconds until the next day starts.
function Day.secondsLeft(): number
	return 86400 - (Day.now() % 86400)
end

return Day
