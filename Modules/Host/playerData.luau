--!strict
-- Only validated 2013 joins use the native Player data API. URLs are formatted
-- synchronously by Players. Never yield between setting a URL and using it.
local Players = game:GetService "Players"
local HttpService = game:GetService "HttpService"
local statusUrl = _PERSISTENCE_URL .. "profiles/status?placeId=" .. _PLACE_ID
local marker = "__MercuryProfileReady"
local root = _PERSISTENCE_URL .. "persistence/profile?placeId=" .. _PLACE_ID
type Session = { url: string, sequence: number }
local sessions: { [Player]: Session } = {}

local function save(player: Player, session: Session, final: boolean)
	session.sequence = session.sequence + 1
	local ok = pcall(function()
		Players:SetSaveDataUrl(session.url .. session.sequence .. (final and "&final=1" or ""))
		player:SaveData()
	end)
	if not ok then
		print("[Mercury]: Could not queue player data save")
	end
end

local function finish(player: Player)
	local session = sessions[player]
	sessions[player] = nil
	if session and player.DataReady and player:LoadBoolean(marker) then
		save(player, session, true)
	end
end
Players.PlayerRemoving:connect(finish)

-- One poller per occupied Studio job. A planned stop leaves loopback active
-- so PlayerRemoving callbacks can update data before the last snapshot.
local polling = false
local function poll()
	while next(sessions) do
		wait(1)
		local ok, status = ypcall(function()
			return HttpService:GetAsync(statusUrl, true)
		end)
		if ok and status == "flush" then
			for player in pairs(sessions) do
				pcall(function()
					player:Kick()
				end)
			end
			wait(0.25)
			for player in pairs(sessions) do
				finish(player)
			end
			break
		end
	end
	polling = false
end

return function(player: Player, ticket: string)
	if _PERSISTENCE_URL == "" or _PLACE_ID <= 0 or player.userId <= 0 then
		return
	end
	-- These URLs are printf format strings. The only directive must be %d.
	if #ticket > 64 or not string.match(ticket, "^[A-Za-z0-9_%-]+$") then
		return
	end
	local url = root .. "&userId=%d&ticket=" .. ticket .. "&sequence="
	local ok = pcall(function()
		Players:SetLoadDataUrl(url .. "0")
		player:LoadData()
	end)
	if not ok then
		print("[Mercury]: Could not start player data load")
		return
	end
	local session = { url = url, sequence = 0 }
	sessions[player] = session

	-- A failed HTTP request can also set DataReady. Never write default
	-- values back unless the Site returned the reserved marker.
	local deadline = tick() + 30
	while player.Parent == Players and not player.DataReady and tick() < deadline do
		wait(0.1)
	end
	if player.Parent ~= Players then
		return
	end
	if not player.DataReady or not player:LoadBoolean(marker) then
		sessions[player] = nil
		print("[Mercury]: Player data unavailable, saving disabled")
		return
	end
	if not polling then
		polling = true
		delay(0, poll)
	end
	while sessions[player] == session do
		wait(60)
		if sessions[player] == session and player.Parent == Players then
			save(player, session, false)
		end
	end
end
