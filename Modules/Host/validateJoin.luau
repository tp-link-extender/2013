--!strict
-- Checks that players joining a server hold a join ticket from the Site, for the hosts of every engine version

local HttpService = game:GetService "HttpService"

local url = "https://" .. _BASE_URL -- can't use the BaseUrl module because ContentProvider.BaseUrl isn't set yet

local function urlEncode(value: string): string
	return (
		tostring(value):gsub("[^%w_%.%-~]", function(char)
			return string.format("%%%02X", string.byte(char))
		end)
	)
end

-- Never log the raw error. The engine may include both tickets in the URL.
local function requestFailure(response: any): string
	local message = string.lower(tostring(response))
	local status = string.match(message, "http%s*[:%s]*(%d%d%d)")
		or string.match(message, "status%s*[:%s]*(%d%d%d)")
	if status then
		return "HTTP " .. status
	elseif string.find(message, "trust check", 1, true) then
		return "HttpService trust check failed"
	elseif
		string.find(message, "enabled", 1, true)
		or string.find(message, "disabled", 1, true)
	then
		return "HttpService disabled"
	elseif
		string.find(message, "permission", 1, true)
		or string.find(message, "identity", 1, true)
	then
		return "HttpService permission denied"
	elseif
		string.find(message, "timed out", 1, true)
		or string.find(message, "timeout", 1, true)
	then
		return "HttpService timeout"
	end
	return "HttpService request failed"
end

local function joinRejectionReason(player: Player, ticket: string): string?
	if _SERVER_TICKET == "" then
		return "missing server ticket"
	end

	local validateUrl = string.format(
		"%s/api/game/validatejoin?ticket=%s&userId=%d&username=%s&placeId=%d&serverTicket=%s",
		url,
		urlEncode(ticket),
		player.userId,
		urlEncode(player.Name),
		_PLACE_ID,
		urlEncode(_SERVER_TICKET)
	)

	-- GetAsync yields, which only ypcall allows in 2013. A one-use ticket must never use a cached response.
	local ok, response = ypcall(function()
		return HttpService:GetAsync(validateUrl, true)
	end)

	if not ok then
		return requestFailure(response)
	end
	if response ~= "OK" then
		return "validation denied"
	end
	return nil
end

-- reject removes a player from the server, which each engine version does differently
return function(player: Player, reject: (player: Player) -> ())
	if _PLACE_ID == 0 then
		return
	end

	-- Wait briefly for the client's character appearance, which carries the join ticket, then check it with the Site
	delay(0, function()
		local deadline = tick() + 10

		while tick() < deadline do
			if player.Parent == nil then
				return
			end

			local appearance = player.CharacterAppearance
			local ticket = type(appearance) == "string"
				and string.match(appearance, "[?&]joinTicket=([^&#]+)")
			if ticket and ticket ~= "" then
				local reason = joinRejectionReason(player, ticket)
				if reason and player.Parent ~= nil then
					print(
						`[Mercury]: Rejected join for user {player.userId} ({reason})`
					)
					reject(player)
				end

				return
			end

			wait(0.1)
		end

		print(
			`[Mercury]: Rejected join without a join ticket for user {player.userId}`
		)
		reject(player)
	end)
end
