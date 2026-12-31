--!strict
-- Checks that players joining a server hold a join ticket from the Site, for the hosts of every engine version

local HttpService = game:GetService "HttpService"

local Site = require "./Site"
local friends = require "./friends"
local removePlayers = require "./removePlayers"

local function joinRejectionReason(player: Player, ticket: string): string?
	if _SERVER_TICKET == "" then
		return "missing server ticket"
	end

	local validateUrl = string.format(
		"%s/api/game/validatejoin?ticket=%s&userId=%d&username=%s&placeId=%d&serverTicket=%s",
		Site.url,
		Site.urlEncode(ticket),
		player.userId,
		Site.urlEncode(player.Name),
		_PLACE_ID,
		Site.urlEncode(_SERVER_TICKET)
	)

	-- GetAsync yields, which only ypcall allows in 2013. A one-use ticket must never use a cached response.
	local ok, response = ypcall(function()
		return HttpService:GetAsync(validateUrl, true)
	end)

	if not ok then
		return Site.requestFailure(response)
	end
	if response ~= "OK" then
		return "validation denied"
	end
	return nil
end

-- reject removes a player from the server, which each engine version does differently
return function(player: Player, reject: (player: Player) -> (), admitted: ((Player, string) -> ())?)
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
				if player.Parent == nil then
					return
				end

				if reason then
					print(
						`[Mercury]: Rejected join for user {player.userId} ({reason})`
					)
					reject(player)
				else
					if admitted then
						local onJoin = admitted
						delay(0, function()
							if player.Parent ~= nil then
								onJoin(player, ticket)
							end
						end)
					end
					friends.admit(player, ticket)
					removePlayers(player, ticket, reject)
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
