local getPermissionLevel = require "./Permission"

local logEvent

return function(...: string)
	if not game.Players.LocalPlayer or getPermissionLevel() < 5 then
		return
	end

	logEvent = logEvent or game:WaitForChild "Log"
	local message = ""
	for _, v in ipairs { ... } do
		message ..= tostring(v) .. " "
	end
	print(message)
	logEvent:Fire(message)
end
