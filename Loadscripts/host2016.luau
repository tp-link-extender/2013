print "[Mercury]: Loaded 2016 Host corescript"

local BadgeService = game:GetService "BadgeService"
local ChangeHistoryService = game:GetService "ChangeHistoryService"
local ContentProvider = game:GetService "ContentProvider"
local HttpService = game:GetService "HttpService"
local InsertService = game:GetService "InsertService"
local Players = game:GetService "Players"
local RunService = game:GetService "RunService"
local ScriptContext = game:GetService "ScriptContext"
local ScriptInformationProvider =
	game:GetService "ScriptInformationProvider" :: ScriptInformationProvider

-- establish this peer as the Server
local NetworkServer = game:GetService "NetworkServer"

local url = "https://" .. _BASE_URL -- can't use the BaseUrl module because ContentProvider.BaseUrl isn't set yet
local mapLoc = _MAP_LOCATION

local function urlEncode(value: string): string
	return (tostring(value):gsub("[^%w_%.%-~]", function(char)
		return string.format("%%%02X", string.byte(char))
	end))
end

local function rejectPlayer(player: Player)
	pcall(function()
		player:Destroy()
	end)
	pcall(function()
		player.Parent = nil
	end)
end

local function validateJoin(player: Player): boolean
	if _PLACE_ID == 0 then
		return true
	end

	if _SERVER_TICKET == "" then
		return false
	end

	local appearance = player.CharacterAppearance
	if type(appearance) ~= "string" then
		return false
	end

	local ticket = string.match(appearance, "[?&]joinTicket=([^&#]+)")
	if not ticket or ticket == "" then
		return false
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

	-- A one-use ticket must never use a cached response
	local ok, response = pcall(function()
		return HttpService:GetAsync(validateUrl, true)
	end)

	return ok and response == "OK"
end

-----------------------------------"CUSTOM" SHARED CODE----------------------------------

pcall(function()
	settings().Network.UseInstancePacketCache = true
end)
pcall(function()
	settings().Network.UsePhysicsPacketCache = true
end)
--pcall(function() settings()["Task Scheduler"].PriorityMethod = Enum.PriorityMethod.FIFO end)
pcall(function()
	settings()["Task Scheduler"].PriorityMethod =
		Enum.PriorityMethod.AccumulatedError
end)

--settings().Network.PhysicsSend = 1 -- 1==RoundRobin
--settings().Network.PhysicsSend = Enum.PhysicsSendMethod.ErrorComputation2
settings().Network.PhysicsSend = Enum.PhysicsSendMethod.TopNErrors
settings().Network.ExperimentalPhysicsEnabled = true
-- "NetworkWaitingForCharacterLogRate is not a valid member of GlobalSettings"
-- settings().NetworkWaitingForCharacterLogRate = 100
pcall(function()
	settings().Diagnostics:LegacyScriptMode()
end)

-----------------------------------START GAME SHARED SCRIPT------------------------------

pcall(function()
	HttpService.HttpEnabled = true
end)

pcall(function()
	ScriptContext:AddStarterScript(37801172)
end)
ScriptContext.ScriptsDisabled = true

game:SetPlaceID(_PLACE_ID, false)
ChangeHistoryService:SetEnabled(false)

if url then
	pcall(function()
		Players:SetAbuseReportUrl(`{url}/AbuseReport/InGameChatHandler.ashx`)
	end)
	pcall(function()
		ScriptInformationProvider:SetAssetUrl(`{url}/asset/`) -- needs trailing / for appended paths, like /asset/GetScriptState.ashx
	end)
	pcall(function()
		ContentProvider:SetBaseUrl(url) -- testing whatever
	end)

	BadgeService:SetPlaceId(_PLACE_ID)

	BadgeService:SetIsBadgeLegalUrl ""
	InsertService:SetBaseSetsUrl(
		`{url}/Game/Tools/InsertAsset.ashx?nsets=10&type=base`
	)
	InsertService:SetUserSetsUrl(
		`{url}/Game/Tools/InsertAsset.ashx?nsets=20&type=user&userid=%d`
	)
	InsertService:SetCollectionUrl(`{url}/Game/Tools/InsertAsset.ashx?sid=%d`)
	InsertService:SetAssetUrl(`{url}/asset?id=%d`)
	InsertService:SetAssetVersionUrl(`{url}/asset?assetversionid=%d`)

	-- idfk
	-- pcall(function()
	-- 	loadfile(`{url}/Game/LoadPlaceInfo.ashx?PlaceId={_PLACE_ID}`)()
	-- end)

	-- also idfk. "let's amputate it" – programmer mindset
	-- pcall(function()
	-- 	if not access then
	-- 		return
	-- 	end
	-- 	loadfile(
	-- 		url
	-- 			.. "/Game/PlaceSpecificScript.ashx?PlaceId="
	-- 			.. _PLACE_ID
	-- 			.. "&"
	-- 			.. access
	-- 	)()
	-- end)
end

--pcall(function() NetworkServer:SetIsPlayerAuthenticationRequired(true) end)
settings().Diagnostics.LuaRamLimit = 0
--settings().Network:SetThroughputSensitivity(0.08, 0.01)
--settings().Network.SendRate = 35
--settings().Network.PhysicsSend = 0  -- 1==RoundRobin

Players.PlayerAdded:connect(function(player)
	print(`Player {player.userId} added`)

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
				if not validateJoin(player) then
					print(`[Mercury]: Rejected join for user {player.userId}`)
					rejectPlayer(player)
				end

				return
			end

			wait(0.1)
		end

		print(`[Mercury]: Rejected join without a join ticket for user {player.userId}`)
		rejectPlayer(player)
	end)
end)

Players.PlayerRemoving:connect(function(player)
	print(`Player {player.userId} leaving`)
end)

if mapLoc and mapLoc ~= "" then
	-- yield so that file load happens in the heartbeat thread
	RunService.Heartbeat:wait()

	-- load the game
	game:Load(mapLoc)
end

-- Map loading can restore HttpEnabled from the place file, and without it every join is rejected
pcall(function()
	HttpService.HttpEnabled = true
end)

-- Now start the connection
NetworkServer:Start(_SERVER_PORT)

ScriptContext:SetTimeout(10)
ScriptContext.ScriptsDisabled = false

------------------------------END START GAME SHARED SCRIPT--------------------------

-- StartGame --
RunService:Run()
