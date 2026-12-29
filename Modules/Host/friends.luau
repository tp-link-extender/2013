--!nonstrict
local Site = require "./Site"
local admitted = setmetatable({}, { __mode = "k" })
local function admittedTicket(player)
	if player.Parent == game:GetService("Players") then return admitted[player] end
end

local function startFriends(storage)
	local players = game:GetService("Players")
	local http = game:GetService("HttpService")
	local remote = Instance.new("RemoteFunction")
	remote.Name = "MercuryFriends"
	remote.RobloxLocked = true
	local busy, nextRead, nextWrite = {}, {}, {}
	local actions = { sync=true, send=true, accept=true, decline=true, cancel=true, unfriend=true }
	players.PlayerRemoving:connect(function(player)
		busy[player], nextRead[player], nextWrite[player] = nil, nil, nil
	end)

	-- The engine supplies the caller. Never accept an actor id or a ticket from the client.
	remote.OnServerInvoke = function(player, proof, action, target, version)
		if type(action) ~= "string" or not actions[action] or type(proof) ~= "string" or #proof ~= 43
			or type(version) ~= "string" or #version > 64 or type(target) ~= "string" or #target > 21 then
			return "denied"
		end
		local ticket = admittedTicket(player)
		if not ticket then return "waiting" end
		local other = "-"
		if action ~= "sync" then
			local peer = players:FindFirstChild(target)
			if not peer or peer == player then return "stale" end
			other = admittedTicket(peer)
			if not other then return "stale" end
		end
		local cooldown = action == "sync" and nextRead or nextWrite
		local now = tick()
		if busy[player] or now < (cooldown[player] or 0) then return "busy" end
		cooldown[player] = now + (action == "sync" and 1 or 0.75)
		busy[player] = true
		local ok, response = ypcall(function()
			local body = http:JSONEncode({
				placeId = _PLACE_ID, serverTicket = _SERVER_TICKET, ticket = ticket, proof = proof,
				target = other, action = action, version = version
			})
			return http:PostAsync(Site.url .. "/api/game/friends", body, Enum.HttpContentType.ApplicationJson)
		end)
		busy[player] = nil
		-- HTTP errors and request data must never be relayed to a player.
		if not ok or type(response) ~= "string" or admittedTicket(player) ~= ticket then return "offline" end
		if response == "ok" or response == "full" or response == "stale" or response == "busy"
			or (action == "sync" and string.sub(response, 1, 3) == "ok\n") then
			return response
		end
		return "offline"
	end
	remote.Parent = game:GetService(storage)
end

return {
	admit = function(player, ticket)
		admitted[player] = ticket
	end,
	start = function(storage)
		if _PLACE_ID == 0 or _SERVER_TICKET == "" then return end
		if not pcall(startFriends, storage) then print("[Mercury]: Friend service unavailable") end
	end,
}
