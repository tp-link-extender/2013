--!strict
-- Removes admitted players which the Site no longer allows in the server, such as those banned since joining, for the hosts of every engine version

local HttpService = game:GetService "HttpService"

local Site = require "./Site"

local checkInterval = 15
local maxTickets = 200 -- the most the Site accepts in one request

type Admitted = {
	player: Player,
	reject: (player: Player) -> (),
}

-- By ticket rather than by user, as two clients of one user share the user id
local admitted: { [string]: Admitted } = {}
local running = false
local lastFailure: string? = nil

-- Never log the response or the tickets
local function ticketsToRemove(tickets: { string }): ({ string }, string?)
	local checkUrl = string.format(
		"%s/api/game/checkplayers?placeId=%d&serverTicket=%s",
		Site.url,
		_PLACE_ID,
		Site.urlEncode(_SERVER_TICKET)
	)

	-- Tickets need no escaping in JSON, as only those of a safe alphabet are admitted. PostAsync yields, which only ypcall allows in 2013
	local ok, response = ypcall(function()
		return HttpService:PostAsync(
			checkUrl,
			`["{table.concat(tickets, '","')}"]`,
			Enum.HttpContentType.ApplicationJson
		)
	end)

	if not ok then
		return {}, Site.requestFailure(response)
	end

	local lines = type(response) == "string"
		and string.match(response .. "\n", "^OK\r?\n(.*)$")
	if not lines then
		return {}, "unexpected response"
	end

	local toRemove = {}
	for ticket in string.gmatch(lines, "[^\r\n]+") do
		table.insert(toRemove, ticket)
	end
	return toRemove, nil
end

local function check(tickets: { string })
	local toRemove, failure = ticketsToRemove(tickets)

	-- Only log a failure once, rather than on every check
	if failure and failure ~= lastFailure then
		print(`[Mercury]: Could not check for removed players ({failure})`)
	end
	lastFailure = failure

	for _, ticket in ipairs(toRemove) do
		local entry = admitted[ticket]
		-- The player may have left during the request
		if entry and entry.player.Parent ~= nil then
			print(
				`[Mercury]: Removing user {entry.player.userId}, who may no longer play here`
			)
			-- If this fails, then the ticket is kept and the next check tries again
			pcall(function()
				entry.reject(entry.player)
			end)
		end
	end
end

-- Splits the tickets of players who are still here into requests, and forgets the rest
local function batches(): { { string } }
	local result: { { string } } = {}
	local current: { string } = {}

	for ticket, entry in pairs(admitted) do
		if entry.player.Parent == nil then
			admitted[ticket] = nil
		else
			if #current == 0 or #current >= maxTickets then
				current = {}
				table.insert(result, current)
			end
			table.insert(current, ticket)
		end
	end

	return result
end

local function run()
	while true do
		wait(checkInterval)

		local pending = batches()
		if #pending == 0 then
			-- The next admitted player starts it again
			running = false
			return
		end

		for _, tickets in ipairs(pending) do
			check(tickets)
		end
	end
end

-- Starts checking a player whose join ticket the Site accepted
return function(player: Player, ticket: string, reject: (player: Player) -> ())
	-- One malformed ticket would make the Site refuse the whole request
	if #ticket > 64 or not string.match(ticket, "^[A-Za-z0-9_%-]+$") then
		return
	end

	admitted[ticket] = { player = player, reject = reject }

	if not running then
		running = true
		delay(0, run)
	end
end
